class_name MimicMushroom
extends AngryCarrot

## Illusion Forest bioluminescent spotted toadstool (`docs/WORLD_DESIGN.md`: Mimic Mushroom).
## Hops rhythmically with a glowing violet-cyan cap and sneaky amber eyes under the brim!

var _hop_clock: float = 0.0
var _cap_mesh: MeshInstance3D
var _mat_cap: StandardMaterial3D


func _ready() -> void:
	max_hp = 44
	contact_damage = 15
	xp_reward = 40
	patrol_radius = 3.4
	aggro_range = 8.4
	attack_range = 2.8
	chase_speed = 3.9
	lunge_speed = 9.0
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_hop_clock += delta * (9.2 if state == State.CHASE else 4.6)
	var b: float = absf(sin(_hop_clock))
	_visual_root.position.y = b * 0.30 if ai_enabled else 0.0

	if _flash_timer > 0.0:
		if is_instance_valid(_cap_mesh):
			_cap_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_cap_mesh):
			_cap_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_cap_mesh):
			_cap_mesh.material_override = _mat_cap


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap_shape: CapsuleShape3D = CapsuleShape3D.new()
	cap_shape.radius = 0.48
	cap_shape.height = 1.25
	col.shape = cap_shape
	col.position = Vector3(0.0, 0.64, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_cap = StandardMaterial3D.new()
	_mat_cap.albedo_color = Color("#8B4CE8")
	_mat_cap.roughness = 0.52
	_mat_cap.emission_enabled = true
	_mat_cap.emission = Color("#6F32CC") * 0.28

	var mat_stalk: StandardMaterial3D = StandardMaterial3D.new()
	mat_stalk.albedo_color = Color("#F5ECDC")
	mat_stalk.roughness = 0.80

	var mat_spot: StandardMaterial3D = StandardMaterial3D.new()
	mat_spot.albedo_color = Color("#5CF2D6")
	mat_spot.emission_enabled = true
	mat_spot.emission = Color("#5DD4D6") * 0.75

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#F7C25A")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#F7C25A") * 0.85

	_mat_orange = _mat_cap
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	var stalk: MeshInstance3D = MeshInstance3D.new()
	var sc: CylinderMesh = CylinderMesh.new()
	sc.top_radius = 0.28
	sc.bottom_radius = 0.34
	sc.height = 0.72
	stalk.mesh = sc
	stalk.material_override = mat_stalk
	stalk.position = Vector3(0.0, 0.36, 0.0)
	_visual_root.add_child(stalk)

	_cap_mesh = MeshInstance3D.new()
	var cs: SphereMesh = SphereMesh.new()
	cs.radius = 0.62
	cs.height = 0.68
	_cap_mesh.mesh = cs
	_cap_mesh.material_override = _mat_cap
	_cap_mesh.position = Vector3(0.0, 0.82, 0.0)
	_visual_root.add_child(_cap_mesh)

	for off: Vector3 in [Vector3(0.0, 1.15, 0.0), Vector3(-0.34, 0.98, -0.22), Vector3(0.34, 0.98, 0.20)]:
		var spot: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.11
		sp.height = 0.16
		spot.mesh = sp
		spot.material_override = mat_spot
		spot.position = off
		_visual_root.add_child(spot)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.075
		es.height = 0.15
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.14, 0.52, -0.30)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap_shape
	hurt_col.position = Vector3(0.0, 0.64, 0.0)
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
	hit_col.position = Vector3(0.0, 0.58, -0.26)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
