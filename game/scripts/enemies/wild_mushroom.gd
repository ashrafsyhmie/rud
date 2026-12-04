class_name WildMushroom
extends AngryCarrot

## Forgotten Jungle slow hopping enemy (`docs/ENEMY_DESIGN.md`: "Mushroom slow hopping enemy").
## Hops rhythmically during patrol/chase with a spotted crimson-coral cap and squishy bounce.

var _hop_clock: float = 0.0
var _cap_mesh: MeshInstance3D
var _stem_mesh: MeshInstance3D
var _mat_cap: StandardMaterial3D
var _mat_stem: StandardMaterial3D


func _ready() -> void:
	max_hp = 40
	contact_damage = 14
	xp_reward = 35
	patrol_radius = 2.8
	aggro_range = 7.4
	attack_range = 2.5
	chase_speed = 2.9
	lunge_speed = 7.8
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	# Rhythmic hopping bounce when moving or telegraphing
	var is_moving: bool = (state == State.PATROL or state == State.CHASE or state == State.ATTACK)
	if ai_enabled and is_moving:
		_hop_clock += delta * (7.5 if state == State.CHASE else 5.2)
		var bounce: float = absf(sin(_hop_clock))
		_visual_root.position.y = bounce * 0.42
		var stretch: float = 1.0 + (bounce - 0.5) * 0.22
		_visual_root.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))
	else:
		_visual_root.position.y = lerpf(_visual_root.position.y, 0.0, 10.0 * delta)
		_visual_root.scale = _visual_root.scale.lerp(Vector3.ONE, 10.0 * delta)

	if _flash_timer > 0.0:
		_set_mush_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_mush_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_mush_override(null)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.46
	cap.height = 1.15
	col.shape = cap
	col.position = Vector3(0.0, 0.58, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_cap = StandardMaterial3D.new()
	_mat_cap.albedo_color = Color("#D94A4A")
	_mat_cap.roughness = 0.78

	_mat_stem = StandardMaterial3D.new()
	_mat_stem.albedo_color = Color("#F2E2C6")
	_mat_stem.roughness = 0.85

	var mat_spot: StandardMaterial3D = StandardMaterial3D.new()
	mat_spot.albedo_color = Color("#FFF8E6")
	mat_spot.roughness = 0.75

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#2E1F14")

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

	# Chubby cream mushroom stem
	_stem_mesh = MeshInstance3D.new()
	var stem_cyl: CylinderMesh = CylinderMesh.new()
	stem_cyl.top_radius = 0.28
	stem_cyl.bottom_radius = 0.36
	stem_cyl.height = 0.62
	stem_cyl.radial_segments = 12
	_stem_mesh.mesh = stem_cyl
	_stem_mesh.material_override = _mat_stem
	_stem_mesh.position = Vector3(0.0, 0.31, 0.0)
	_visual_root.add_child(_stem_mesh)

	# Wide domed crimson-coral mushroom cap
	_cap_mesh = MeshInstance3D.new()
	var cap_sph: SphereMesh = SphereMesh.new()
	cap_sph.radius = 0.58
	cap_sph.height = 0.64
	cap_sph.radial_segments = 14
	cap_sph.rings = 8
	_cap_mesh.mesh = cap_sph
	_cap_mesh.material_override = _mat_cap
	_cap_mesh.position = Vector3(0.0, 0.78, 0.0)
	_visual_root.add_child(_cap_mesh)

	# Cream spots around the cap
	var spot_offsets: Array[Vector3] = [
		Vector3(0.0, 1.06, -0.18),
		Vector3(0.36, 0.90, -0.22),
		Vector3(-0.36, 0.90, -0.22),
		Vector3(0.32, 0.92, 0.28),
		Vector3(-0.32, 0.92, 0.28),
	]
	for sp_pos: Vector3 in spot_offsets:
		var spot: MeshInstance3D = MeshInstance3D.new()
		var sp_m: SphereMesh = SphereMesh.new()
		sp_m.radius = 0.11
		sp_m.height = 0.12
		spot.mesh = sp_m
		spot.material_override = mat_spot
		spot.position = sp_pos
		_visual_root.add_child(spot)

	# Goofy grumpy eyes on the stem
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.065
		es.height = 0.13
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.12, 0.44, -0.31)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.58, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 7.2
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.68
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.54, -0.20)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_mush_override(mat: Material) -> void:
	if is_instance_valid(_cap_mesh):
		_cap_mesh.material_override = mat if mat != null else _mat_cap
	if is_instance_valid(_stem_mesh):
		_stem_mesh.material_override = mat if mat != null else _mat_stem
