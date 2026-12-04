class_name InvisibleSlime
extends AngryCarrot

## Illusion Forest shimmering phase-cloak gel (`docs/WORLD_DESIGN.md`: Invisible Slime).
## Pulses semi-translucent while patrolling and shimmers brightly visible when chasing/telegraphing!

var _phase_clock: float = 0.0
var _blob_mesh: MeshInstance3D
var _mat_cloak: StandardMaterial3D


func _ready() -> void:
	max_hp = 42
	contact_damage = 14
	xp_reward = 40
	patrol_radius = 3.6
	aggro_range = 8.4
	attack_range = 2.7
	chase_speed = 4.0
	lunge_speed = 9.1
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_phase_clock += delta * 5.2
	var b: float = absf(sin(_phase_clock))
	_visual_root.position.y = b * 0.24 if ai_enabled else 0.0
	var target_alpha: float = 0.88 if (state == State.CHASE or state == State.ATTACK) else (0.34 + 0.22 * sin(_phase_clock * 0.7))
	_mat_cloak.albedo_color.a = clampf(target_alpha, 0.28, 0.92)

	if _flash_timer > 0.0:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_cloak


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

	_mat_cloak = StandardMaterial3D.new()
	_mat_cloak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cloak.albedo_color = Color(0.58, 0.90, 1.0, 0.45)
	_mat_cloak.roughness = 0.18
	_mat_cloak.emission_enabled = true
	_mat_cloak.emission = Color("#A07BEF") * 0.38

	var mat_spark: StandardMaterial3D = StandardMaterial3D.new()
	mat_spark.albedo_color = Color("#F7C25A")
	mat_spark.emission_enabled = true
	mat_spark.emission = Color("#F7C25A") * 0.80

	_mat_orange = _mat_cloak
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#F7C25A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.60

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
	_blob_mesh.material_override = _mat_cloak
	_blob_mesh.position = Vector3(0.0, 0.39, 0.0)
	_visual_root.add_child(_blob_mesh)

	# Visible floating golden core prism inside the translucent gel so kids can always spot its silhouette!
	var core: MeshInstance3D = MeshInstance3D.new()
	var cp: PrismMesh = PrismMesh.new()
	cp.size = Vector3(0.24, 0.32, 0.24)
	core.mesh = cp
	core.material_override = mat_spark
	core.position = Vector3(0.0, 0.42, 0.0)
	_visual_root.add_child(core)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.075
		es.height = 0.15
		eye.mesh = es
		eye.material_override = mat_spark
		eye.position = Vector3(side * 0.15, 0.46, -0.42)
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
