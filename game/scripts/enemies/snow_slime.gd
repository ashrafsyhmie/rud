class_name SnowSlime
extends AngryCarrot

## Frozen Kingdom bouncy frost-blue snow blob (`docs/WORLD_DESIGN.md`: Snow Slime).
## Squishes across the snow with crystalline ice-prism ears and frosty sparkle cheeks.

var _squish_clock: float = 0.0
var _blob_mesh: MeshInstance3D
var _mat_snow: StandardMaterial3D


func _ready() -> void:
	max_hp = 40
	contact_damage = 14
	xp_reward = 35
	patrol_radius = 3.5
	aggro_range = 8.2
	attack_range = 2.7
	chase_speed = 3.9
	lunge_speed = 9.0
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_squish_clock += delta * (8.6 if state == State.CHASE else 4.3)
	var b: float = absf(sin(_squish_clock))
	_visual_root.position.y = b * 0.28 if ai_enabled else 0.0
	var sy: float = 0.85 + b * 0.30
	_visual_root.scale = Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy))

	if _flash_timer > 0.0:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_snow


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 0.96
	col.shape = cap
	col.position = Vector3(0.0, 0.48, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_snow = StandardMaterial3D.new()
	_mat_snow.albedo_color = Color("#8CE0FF")
	_mat_snow.roughness = 0.28
	_mat_snow.emission_enabled = true
	_mat_snow.emission = Color("#5BA8FF") * 0.25

	var mat_crystal: StandardMaterial3D = StandardMaterial3D.new()
	mat_crystal.albedo_color = Color("#E6FBFF")
	mat_crystal.emission_enabled = true
	mat_crystal.emission = Color("#5DD4D6") * 0.55

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#1F2A38")

	_mat_orange = _mat_snow
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#F7C25A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	_blob_mesh = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.50
	sph.height = 0.80
	_blob_mesh.mesh = sph
	_blob_mesh.material_override = _mat_snow
	_blob_mesh.position = Vector3(0.0, 0.39, 0.0)
	_visual_root.add_child(_blob_mesh)

	# Twin ice-crystal crown spikes on top
	for side: float in [-1.0, 1.0]:
		var spike: MeshInstance3D = MeshInstance3D.new()
		var pr: PrismMesh = PrismMesh.new()
		pr.size = Vector3(0.18, 0.32, 0.18)
		spike.mesh = pr
		spike.material_override = mat_crystal
		spike.position = Vector3(side * 0.22, 0.82, 0.0)
		spike.rotation_degrees.z = -side * 18.0
		_visual_root.add_child(spike)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.08
		es.height = 0.16
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.16, 0.46, -0.44)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.48, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.8
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.66
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.44, -0.25)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
