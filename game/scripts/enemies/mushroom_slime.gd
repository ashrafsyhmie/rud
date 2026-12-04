class_name MushroomSlime
extends AngryCarrot

## Chaotic Backyard slow hopping garden shroom-blob (`docs/WORLD_DESIGN.md` & `docs/ENEMY_DESIGN.md`: Mushroom Slime).
## Bounces gently along the stepping stones with a warm terracotta-orange cap and cream spots!

var _hop_clock: float = 0.0
var _cap_mesh: MeshInstance3D
var _mat_cap: StandardMaterial3D


func _ready() -> void:
	max_hp = 36
	contact_damage = 11
	xp_reward = 30
	patrol_radius = 3.2
	aggro_range = 7.8
	attack_range = 2.6
	chase_speed = 3.4
	lunge_speed = 8.2
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_hop_clock += delta * (8.2 if state == State.CHASE else 4.0)
	var b: float = absf(sin(_hop_clock))
	_visual_root.position.y = b * 0.26 if ai_enabled else 0.0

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
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.10
	col.shape = cap
	col.position = Vector3(0.0, 0.56, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_cap = StandardMaterial3D.new()
	_mat_cap.albedo_color = Color("#D96B38")
	_mat_cap.roughness = 0.62

	var mat_cream: StandardMaterial3D = StandardMaterial3D.new()
	mat_cream.albedo_color = Color("#FFF3DC")

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#2B1F16")

	_mat_orange = _mat_cap
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#F7C25A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	var base_blob: MeshInstance3D = MeshInstance3D.new()
	var bs: SphereMesh = SphereMesh.new()
	bs.radius = 0.36
	bs.height = 0.62
	base_blob.mesh = bs
	base_blob.material_override = mat_cream
	base_blob.position = Vector3(0.0, 0.32, 0.0)
	_visual_root.add_child(base_blob)

	_cap_mesh = MeshInstance3D.new()
	var cs: SphereMesh = SphereMesh.new()
	cs.radius = 0.54
	cs.height = 0.58
	_cap_mesh.mesh = cs
	_cap_mesh.material_override = _mat_cap
	_cap_mesh.position = Vector3(0.0, 0.72, 0.0)
	_visual_root.add_child(_cap_mesh)

	for off: Vector3 in [Vector3(0.0, 1.00, 0.0), Vector3(-0.28, 0.86, -0.18), Vector3(0.28, 0.86, 0.18)]:
		var spot: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.095
		sp.height = 0.14
		spot.mesh = sp
		spot.material_override = mat_cream
		spot.position = off
		_visual_root.add_child(spot)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.07
		es.height = 0.14
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.13, 0.42, -0.32)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.56, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.4
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.64
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.48, -0.24)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
