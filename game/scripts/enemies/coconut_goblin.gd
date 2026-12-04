class_name CoconutGoblin
extends AngryCarrot

## Forgotten Jungle goofy skirmisher (`docs/WORLD_DESIGN.md`: Coconut Goblin).
## Fast coconut-shelled goblin with leafy mohawk and oversized ears that darts in for quick bonks.

var _wobble_clock: float = 0.0
var _shell_mesh: MeshInstance3D
var _mat_shell: StandardMaterial3D


func _ready() -> void:
	max_hp = 30
	contact_damage = 11
	xp_reward = 30
	patrol_radius = 4.0
	aggro_range = 8.8
	attack_range = 3.1
	chase_speed = 5.1
	lunge_speed = 10.2
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	if ai_enabled and (state == State.PATROL or state == State.CHASE):
		_wobble_clock += delta * (12.0 if state == State.CHASE else 6.5)
		_visual_root.rotation_degrees.z = sin(_wobble_clock) * 9.5
	else:
		_visual_root.rotation_degrees.z = lerpf(_visual_root.rotation_degrees.z, 0.0, 10.0 * delta)

	if _flash_timer > 0.0:
		if is_instance_valid(_shell_mesh):
			_shell_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_shell_mesh):
			_shell_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_shell_mesh):
			_shell_mesh.material_override = _mat_shell


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.0
	col.shape = cap
	col.position = Vector3(0.0, 0.50, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_shell = StandardMaterial3D.new()
	_mat_shell.albedo_color = Color("#6B4226")
	_mat_shell.roughness = 0.86

	var mat_skin: StandardMaterial3D = StandardMaterial3D.new()
	mat_skin.albedo_color = Color("#88B844")
	mat_skin.roughness = 0.80

	var mat_leaf: StandardMaterial3D = StandardMaterial3D.new()
	mat_leaf.albedo_color = Color("#4E9F6E")
	mat_leaf.roughness = 0.78

	var mat_eye_white: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye_white.albedo_color = Color("#FFF8E6")

	var mat_pupil: StandardMaterial3D = StandardMaterial3D.new()
	mat_pupil.albedo_color = Color("#2E1F14")

	_mat_orange = _mat_shell
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#F7C25A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.5

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Round hairy coconut body
	_shell_mesh = MeshInstance3D.new()
	var coco: SphereMesh = SphereMesh.new()
	coco.radius = 0.40
	coco.height = 0.84
	coco.radial_segments = 12
	_shell_mesh.mesh = coco
	_shell_mesh.material_override = _mat_shell
	_shell_mesh.position = Vector3(0.0, 0.56, 0.0)
	_visual_root.add_child(_shell_mesh)

	# Pointy green goblin ears & feet
	for side: float in [-1.0, 1.0]:
		var ear: MeshInstance3D = MeshInstance3D.new()
		var ec: CylinderMesh = CylinderMesh.new()
		ec.top_radius = 0.03
		ec.bottom_radius = 0.13
		ec.height = 0.36
		ear.mesh = ec
		ear.material_override = mat_skin
		ear.position = Vector3(side * 0.44, 0.66, 0.0)
		ear.rotation_degrees.z = -side * 72.0
		_visual_root.add_child(ear)

		var foot: MeshInstance3D = MeshInstance3D.new()
		var fb: BoxMesh = BoxMesh.new()
		fb.size = Vector3(0.16, 0.16, 0.24)
		foot.mesh = fb
		foot.material_override = mat_skin
		foot.position = Vector3(side * 0.16, 0.10, -0.04)
		_visual_root.add_child(foot)

		# Goofy wide eyes
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.10
		es.height = 0.20
		eye.mesh = es
		eye.material_override = mat_eye_white
		eye.position = Vector3(side * 0.14, 0.64, -0.34)
		_visual_root.add_child(eye)

		var pupil: MeshInstance3D = MeshInstance3D.new()
		var ps: SphereMesh = SphereMesh.new()
		ps.radius = 0.05
		ps.height = 0.10
		pupil.mesh = ps
		pupil.material_override = mat_pupil
		pupil.position = Vector3(side * 0.14, 0.64, -0.42)
		_visual_root.add_child(pupil)

	# Palm-leaf tuft on top of coconut shell
	for leaf_yaw: float in [-35.0, 35.0, 180.0]:
		var frond: MeshInstance3D = MeshInstance3D.new()
		var fbox: BoxMesh = BoxMesh.new()
		fbox.size = Vector3(0.14, 0.05, 0.38)
		frond.mesh = fbox
		frond.material_override = mat_leaf
		frond.position = Vector3(0.0, 0.98, 0.0)
		frond.rotation_degrees = Vector3(-18.0, leaf_yaw, 0.0)
		_visual_root.add_child(frond)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.50, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.2
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.60
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.50, -0.26)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
