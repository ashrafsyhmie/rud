class_name PlayerRud
extends CharacterBody3D

## Third-person RUD controller. The visual character is the refreshed RudModel
## (scenes/player/rud_model.tscn); node layout lives in scenes/player/player_rud.tscn:
##   BodyCollision, ModelPivot/{RudModel, SwordWeapon}, CameraPivot/SpringArm/Camera, PlayerHurtbox.
## If instantiated with PlayerRud.new() the same parts are built in code as a fallback.

signal took_ordinary_hit(damage: int, knockback: Vector3)

const MODEL_SCENE_PATH: String = "res://scenes/player/rud_model.tscn"
const SWORD_SCENE_PATH: String = "res://scenes/player/weapons/sword_weapon.tscn"
const SWORD_MOUNT_POS: Vector3 = Vector3(0.52, 0.45, -0.22)

const MOVE_SPEED: float = 6.2
const ACCELERATION: float = 18.0
const JUMP_VELOCITY: float = 6.8
const GRAVITY: float = 18.5
const MOUSE_SENSITIVITY: float = 0.0028

var controls_enabled: bool = true
var upgrade_state: UpgradeState
var reduced_motion: bool = false:
	set(value):
		reduced_motion = value
		if _model != null:
			_model.reduced_motion = value

var _camera_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _model_pivot: Node3D
var _model: RudModel
var _sword: SwordWeapon
var _hurtbox: Hurtbox3D
var _knockback_velocity: Vector3 = Vector3.ZERO
var _invuln_timer: float = 0.0


func _ready() -> void:
	collision_layer = 2 # Player
	collision_mask = 1  # Environment
	if get_node_or_null("ModelPivot") == null:
		_build_default_parts()
	_bind_parts()


func set_controls_enabled(enabled: bool, capture_mouse: bool = false) -> void:
	controls_enabled = enabled
	if not enabled:
		velocity.x = 0.0
		velocity.z = 0.0
	if capture_mouse and enabled:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func reset_at_position(world_pos: Vector3) -> void:
	global_position = world_pos
	velocity = Vector3.ZERO
	_knockback_velocity = Vector3.ZERO
	_invuln_timer = 0.5


func play_hit_reaction() -> void:
	if _model != null:
		_model.play_hit()


func play_celebrate() -> void:
	if _model != null:
		_model.play_celebrate()


func set_sword_base_damage_override(new_base_damage: int) -> void:
	if _sword != null:
		_sword.override_base_damage = new_base_damage


func apply_customization(skin_id: String, weapon_id: String) -> void:
	if _model != null:
		_model.apply_skin_variant(skin_id)
		_model.set_builtin_sword_visible(false)
	if _sword != null:
		_sword.apply_weapon_preset(weapon_id)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		_camera_pivot.rotate_y(-motion.relative.x * MOUSE_SENSITIVITY)
		_spring_arm.rotation.x = clampf(
			_spring_arm.rotation.x - motion.relative.y * MOUSE_SENSITIVITY,
			deg_to_rad(-55.0),
			deg_to_rad(-8.0)
		)
	elif event.is_action_pressed("attack"):
		if _sword != null:
			_sword.try_attack(upgrade_state)


func _physics_process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif controls_enabled and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var move_dir: Vector3 = Vector3.ZERO
	if controls_enabled:
		var cam_turn: float = Input.get_axis("cam_right", "cam_left")
		if absf(cam_turn) > 0.01:
			_camera_pivot.rotate_y(cam_turn * 2.1 * delta)
		var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if absf(input_vec.x) > 0.15 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and absf(cam_turn) <= 0.01:
			_camera_pivot.rotate_y(-input_vec.x * 0.65 * delta)
		var cam_basis: Basis = Basis(Vector3.UP, _camera_pivot.rotation.y)
		move_dir = (cam_basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()

	var target_horiz: Vector3 = move_dir * MOVE_SPEED + _knockback_velocity
	velocity.x = move_toward(velocity.x, target_horiz.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, target_horiz.z, ACCELERATION * delta)
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 16.0 * delta)

	if move_dir.length_squared() > 0.01:
		var target_yaw: float = atan2(-move_dir.x, -move_dir.z)
		_model_pivot.rotation.y = lerp_angle(_model_pivot.rotation.y, target_yaw, 12.0 * delta)

	move_and_slide()

	if _model != null:
		var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
		_model.update_animation(delta, horizontal_speed / MOVE_SPEED, is_on_floor(), velocity.y)


func _on_hurtbox_hurt(damage: int, knockback: Vector3) -> void:
	if _invuln_timer > 0.0:
		return
	_invuln_timer = 0.65
	_knockback_velocity = Vector3(knockback.x, 0.0, knockback.z)
	play_hit_reaction()
	took_ordinary_hit.emit(damage, knockback)


func _bind_parts() -> void:
	_model_pivot = get_node("ModelPivot") as Node3D
	_model = get_node_or_null("ModelPivot/RudModel") as RudModel
	_sword = get_node_or_null("ModelPivot/SwordWeapon") as SwordWeapon
	_camera_pivot = get_node("CameraPivot") as Node3D
	_spring_arm = get_node("CameraPivot/SpringArm") as SpringArm3D
	_camera = get_node("CameraPivot/SpringArm/Camera") as Camera3D
	_hurtbox = get_node("PlayerHurtbox") as Hurtbox3D
	_hurtbox.hurt.connect(_on_hurtbox_hurt)
	if _model != null:
		_model.reduced_motion = reduced_motion
	if _sword != null and _model != null:
		_sword.swung.connect(_model.play_attack)
		_sword.swung.connect(func() -> void: SfxService.trigger("swing"))


func _build_default_parts() -> void:
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.15

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "BodyCollision"
	col.shape = capsule
	col.position = Vector3(0.0, 0.58, 0.0)
	add_child(col)

	var pivot: Node3D = Node3D.new()
	pivot.name = "ModelPivot"
	add_child(pivot)

	if ResourceLoader.exists(MODEL_SCENE_PATH):
		var model_node: Node = (load(MODEL_SCENE_PATH) as PackedScene).instantiate()
		model_node.name = "RudModel"
		pivot.add_child(model_node)

	var sword_node: Node3D = null
	if ResourceLoader.exists(SWORD_SCENE_PATH):
		sword_node = (load(SWORD_SCENE_PATH) as PackedScene).instantiate() as Node3D
	if sword_node == null:
		sword_node = SwordWeapon.new()
	sword_node.name = "SwordWeapon"
	sword_node.position = SWORD_MOUNT_POS
	pivot.add_child(sword_node)

	var cam_pivot: Node3D = Node3D.new()
	cam_pivot.name = "CameraPivot"
	cam_pivot.position = Vector3(0.0, 1.15, 0.0)
	add_child(cam_pivot)

	var arm: SpringArm3D = SpringArm3D.new()
	arm.name = "SpringArm"
	arm.spring_length = 5.2
	arm.collision_mask = 1
	arm.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	cam_pivot.add_child(arm)

	var cam: Camera3D = Camera3D.new()
	cam.name = "Camera"
	cam.current = true
	cam.fov = 65.0
	arm.add_child(cam)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.name = "PlayerHurtbox"
	hurtbox.collision_layer = 2
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = capsule
	hurt_col.position = Vector3(0.0, 0.58, 0.0)
	hurtbox.add_child(hurt_col)
	add_child(hurtbox)
