class_name AngryCarrot
extends CharacterBody3D

## Backyard melee enemy reusing the canonical 7-state machine:
## IDLE, PATROL, CHASE, TELEGRAPH, ATTACK, RECOVER, DEFEATED.

signal defeated(xp_reward: int)

enum State {
	IDLE,
	PATROL,
	CHASE,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	DEFEATED,
}

@export var max_hp: int = 30
@export var contact_damage: int = 10
@export var xp_reward: int = 25
@export var patrol_radius: float = 3.2
@export var aggro_range: float = 7.5
@export var attack_range: float = 2.6
@export var chase_speed: float = 4.1
@export var lunge_speed: float = 8.6
@export var armor_reduction: int = 0

var speed_multiplier: float = 1.0
var ai_enabled: bool = true
var target_player: Node3D = null
var current_hp: int = 30
var state: int = State.IDLE

var _spawn_origin: Vector3 = Vector3.ZERO
var _patrol_point: Vector3 = Vector3.ZERO
var _charge_dir: Vector3 = Vector3.FORWARD
var _state_timer: float = 0.0
var _flash_timer: float = 0.0
var _knockback: Vector3 = Vector3.ZERO

var _visual_root: Node3D
var _body_mesh: MeshInstance3D
var _mat_orange: StandardMaterial3D
var _mat_telegraph: StandardMaterial3D
var _mat_hit: StandardMaterial3D
var _hitbox: Hitbox3D

const GRAVITY: float = 18.5
const AGGRO_RANGE: float = 7.5
const ATTACK_RANGE: float = 2.6


func _ready() -> void:
	collision_layer = 4 # OrdinaryEnemy
	collision_mask = 1  # Environment
	current_hp = max_hp
	_spawn_origin = global_position
	_pick_next_patrol_point()
	_build_carrot_actor()
	_enter_state(State.IDLE, 0.8)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0 and state != State.TELEGRAPH:
			_body_mesh.material_override = _mat_orange

	if not ai_enabled and state != State.DEFEATED:
		if _hitbox != null and _hitbox.active:
			_hitbox.set_active(false)
		if state == State.TELEGRAPH or state == State.ATTACK:
			_visual_root.rotation_degrees.x = 0.0
			_enter_state(State.IDLE, 0.5)
		velocity.x = _knockback.x
		velocity.z = _knockback.z
		_knockback = _knockback.move_toward(Vector3.ZERO, 18.0 * delta)
		move_and_slide()
		return

	_state_timer = maxf(0.0, _state_timer - delta)
	var horiz: Vector3 = Vector3.ZERO

	match state:
		State.IDLE:
			if _can_aggro_player():
				_enter_state(State.CHASE, 0.0)
			elif _state_timer <= 0.0:
				_pick_next_patrol_point()
				_enter_state(State.PATROL, 3.0)
		State.PATROL:
			if _can_aggro_player():
				_enter_state(State.CHASE, 0.0)
			else:
				var to_pt: Vector3 = _patrol_point - global_position
				to_pt.y = 0.0
				if to_pt.length() < 0.45 or _state_timer <= 0.0:
					_enter_state(State.IDLE, 1.1)
				else:
					horiz = to_pt.normalized() * (2.4 * speed_multiplier)
		State.CHASE:
			if target_player == null or not is_instance_valid(target_player):
				_enter_state(State.IDLE, 1.0)
			else:
				var to_p: Vector3 = target_player.global_position - global_position
				to_p.y = 0.0
				var dist: float = to_p.length()
				if dist > aggro_range * 1.45:
					_enter_state(State.PATROL, 2.5)
				elif dist <= attack_range:
					_charge_dir = to_p.normalized() if dist > 0.01 else -global_transform.basis.z
					_enter_state(State.TELEGRAPH, 0.55)
				else:
					horiz = to_p.normalized() * (chase_speed * speed_multiplier)
		State.TELEGRAPH:
			_visual_root.rotation_degrees.x = -18.0
			if _state_timer <= 0.0:
				_visual_root.rotation_degrees.x = 18.0
				_hitbox.set_active(true, contact_damage)
				_enter_state(State.ATTACK, 0.38)
		State.ATTACK:
			horiz = _charge_dir * (lunge_speed * speed_multiplier)
			if _state_timer <= 0.0:
				_hitbox.set_active(false)
				_visual_root.rotation_degrees.x = 0.0
				_enter_state(State.RECOVER, 0.75)
		State.RECOVER:
			if _state_timer <= 0.0:
				_enter_state(State.CHASE if _can_aggro_player() else State.IDLE, 0.6)
		State.DEFEATED:
			var shrink: float = clampf(_state_timer / 0.35, 0.01, 1.0)
			_visual_root.scale = Vector3.ONE * shrink
			if _state_timer <= 0.0:
				queue_free()
				return

	velocity.x = horiz.x + _knockback.x
	velocity.z = horiz.z + _knockback.z
	_knockback = _knockback.move_toward(Vector3.ZERO, 18.0 * delta)

	if horiz.length_squared() > 0.02:
		var yaw: float = atan2(-horiz.x, -horiz.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, yaw, 10.0 * delta)

	move_and_slide()


func _enter_state(next_state: int, duration: float) -> void:
	state = next_state
	_state_timer = duration
	if state == State.TELEGRAPH:
		_body_mesh.material_override = _mat_telegraph
	elif _flash_timer <= 0.0 and _body_mesh != null:
		_body_mesh.material_override = _mat_orange


func _can_aggro_player() -> bool:
	if target_player == null or not is_instance_valid(target_player):
		return false
	return global_position.distance_to(target_player.global_position) <= aggro_range


func _pick_next_patrol_point() -> void:
	var angle: float = randf() * TAU
	var dist: float = randf_range(1.2, patrol_radius)
	_patrol_point = _spawn_origin + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)


func _on_hurtbox_hurt(damage: int, knockback: Vector3) -> void:
	if state == State.DEFEATED:
		return
	var effective_damage: int = maxi(1, damage - armor_reduction) if armor_reduction > 0 else maxi(0, damage)
	current_hp = maxi(0, current_hp - effective_damage)
	_knockback = Vector3(knockback.x, 0.0, knockback.z)
	_flash_timer = 0.16
	_body_mesh.material_override = _mat_hit

	if current_hp <= 0:
		SfxService.trigger("defeat")
		_hitbox.set_active(false)
		collision_layer = 0
		_enter_state(State.DEFEATED, 0.35)
		defeated.emit(xp_reward)
	else:
		SfxService.trigger("hit")


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.15
	col.shape = cap
	col.position = Vector3(0.0, 0.58, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_orange = StandardMaterial3D.new()
	_mat_orange.albedo_color = Color("#E87428")
	_mat_orange.roughness = 0.82

	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FFD15C")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#E8873C") * 0.4

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF1D6")

	var mat_leaf: StandardMaterial3D = StandardMaterial3D.new()
	mat_leaf.albedo_color = Color("#5DAE3B")
	mat_leaf.roughness = 0.85

	var mat_brow: StandardMaterial3D = StandardMaterial3D.new()
	mat_brow.albedo_color = Color("#2B2B2B")

	_body_mesh = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.34
	cone.bottom_radius = 0.10
	cone.height = 1.05
	cone.radial_segments = 10
	_body_mesh.mesh = cone
	_body_mesh.material_override = _mat_orange
	_body_mesh.position = Vector3(0.0, 0.56, 0.0)
	_visual_root.add_child(_body_mesh)

	var crest: MeshInstance3D = MeshInstance3D.new()
	var leaf_cyl: CylinderMesh = CylinderMesh.new()
	leaf_cyl.top_radius = 0.26
	leaf_cyl.bottom_radius = 0.06
	leaf_cyl.height = 0.34
	crest.mesh = leaf_cyl
	crest.material_override = mat_leaf
	crest.position = Vector3(0.0, 1.20, 0.0)
	_visual_root.add_child(crest)

	# Angry eyebrows
	for side: float in [-1.0, 1.0]:
		var brow: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.16, 0.04, 0.04)
		brow.mesh = box
		brow.material_override = mat_brow
		brow.position = Vector3(side * 0.11, 0.78, -0.31)
		brow.rotation_degrees.z = -side * 22.0
		_visual_root.add_child(brow)

	# Enemy Hurtbox (Layer 3 = bit 4 OrdinaryEnemy)
	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.58, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	# Charge Attack Hitbox (masks Layer 2 = Player)
	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.0
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.58
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.58, -0.22)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
