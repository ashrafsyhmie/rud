class_name MirrorGhost
extends AngryCarrot

## Illusion Forest floating silver-mirror phantom (`docs/WORLD_DESIGN.md`: Mirror Ghost).
## Hovers inside an ornate golden diamond frame and dashes forward with long reach!

var _float_clock: float = 0.0
var _glass_mesh: MeshInstance3D
var _frame_pivot: Node3D
var _mat_glass: StandardMaterial3D


func _ready() -> void:
	max_hp = 38
	contact_damage = 15
	xp_reward = 45
	patrol_radius = 4.0
	aggro_range = 9.2
	attack_range = 3.9
	chase_speed = 4.3
	lunge_speed = 10.0
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_float_clock += delta * (7.0 if state == State.CHASE else 3.8)
	if ai_enabled:
		_visual_root.position.y = 0.72 + sin(_float_clock) * 0.16
		if _frame_pivot != null:
			_frame_pivot.rotation.z = deg_to_rad(45.0) + sin(_float_clock * 0.6) * 0.12

	if _flash_timer > 0.0:
		if is_instance_valid(_glass_mesh):
			_glass_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_glass_mesh):
			_glass_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_glass_mesh):
			_glass_mesh.material_override = _mat_glass


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.46
	cap.height = 1.35
	col.shape = cap
	col.position = Vector3(0.0, 0.76, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.position = Vector3(0.0, 0.72, 0.0)
	add_child(_visual_root)

	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color("#B8F2FF")
	_mat_glass.roughness = 0.12
	_mat_glass.metallic = 0.45
	_mat_glass.emission_enabled = true
	_mat_glass.emission = Color("#5DD4D6") * 0.42

	var mat_gold: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold.albedo_color = Color("#F7C25A")
	mat_gold.roughness = 0.35
	mat_gold.metallic = 0.35

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#8B4CE8")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#A07BEF") * 0.85

	_mat_orange = _mat_glass
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.60

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	_frame_pivot = Node3D.new()
	_frame_pivot.rotation_degrees.z = 45.0
	_visual_root.add_child(_frame_pivot)

	var frame_box: MeshInstance3D = MeshInstance3D.new()
	var fb: BoxMesh = BoxMesh.new()
	fb.size = Vector3(0.84, 0.84, 0.14)
	frame_box.mesh = fb
	frame_box.material_override = mat_gold
	_frame_pivot.add_child(frame_box)

	_glass_mesh = MeshInstance3D.new()
	var gb: BoxMesh = BoxMesh.new()
	gb.size = Vector3(0.66, 0.66, 0.18)
	_glass_mesh.mesh = gb
	_glass_mesh.material_override = _mat_glass
	_frame_pivot.add_child(_glass_mesh)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.08
		es.height = 0.16
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.14, 0.05, -0.14)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.76, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 7.0
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.68
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.72, -0.28)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
