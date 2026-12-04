class_name AngrySnowman
extends AngryCarrot

## Frozen Kingdom grumpy 3-tier snowball brawler (`docs/WORLD_DESIGN.md`: Angry Snowman).
## Waddles with a carrot nose, coal buttons, twig arms, and stovepipe hat!

var _waddle_clock: float = 0.0
var _snow_meshes: Array[MeshInstance3D] = []
var _mat_white: StandardMaterial3D


func _ready() -> void:
	max_hp = 48
	contact_damage = 16
	xp_reward = 45
	patrol_radius = 3.2
	aggro_range = 8.4
	attack_range = 2.8
	chase_speed = 3.6
	lunge_speed = 8.4
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_waddle_clock += delta * (9.0 if state == State.CHASE else 4.5)
	_visual_root.rotation.z = sin(_waddle_clock) * 0.10 if ai_enabled else 0.0

	if _flash_timer > 0.0:
		_set_snow_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_snow_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_snow_override(_mat_white)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.50
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.78, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_white = StandardMaterial3D.new()
	_mat_white.albedo_color = Color("#F2FAFF")
	_mat_white.roughness = 0.72

	var mat_carrot: StandardMaterial3D = StandardMaterial3D.new()
	mat_carrot.albedo_color = Color("#EF8D3A")

	var mat_coal: StandardMaterial3D = StandardMaterial3D.new()
	mat_coal.albedo_color = Color("#242830")

	var mat_scarf: StandardMaterial3D = StandardMaterial3D.new()
	mat_scarf.albedo_color = Color("#E84A5F")

	var mat_twig: StandardMaterial3D = StandardMaterial3D.new()
	mat_twig.albedo_color = Color("#6E4427")

	_mat_orange = _mat_white
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF8A65")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#FF6B6B") * 0.50

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Bottom, middle, and head snowballs
	for tier_spec: Array in [[0.52, 0.46], [0.40, 1.06], [0.31, 1.56]]:
		var sb: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = float(tier_spec[0])
		sp.height = float(tier_spec[0]) * 1.9
		sb.mesh = sp
		sb.material_override = _mat_white
		sb.position = Vector3(0.0, float(tier_spec[1]), 0.0)
		_visual_root.add_child(sb)
		_snow_meshes.append(sb)

	# Red winter scarf ring
	var scarf: MeshInstance3D = MeshInstance3D.new()
	var sc_cyl: CylinderMesh = CylinderMesh.new()
	sc_cyl.top_radius = 0.34
	sc_cyl.bottom_radius = 0.36
	sc_cyl.height = 0.14
	scarf.mesh = sc_cyl
	scarf.material_override = mat_scarf
	scarf.position = Vector3(0.0, 1.32, 0.0)
	_visual_root.add_child(scarf)

	# Pointy orange carrot nose facing -Z (enemy forward)
	var nose: MeshInstance3D = MeshInstance3D.new()
	var nc: CylinderMesh = CylinderMesh.new()
	nc.top_radius = 0.02
	nc.bottom_radius = 0.07
	nc.height = 0.34
	nose.mesh = nc
	nose.material_override = mat_carrot
	nose.position = Vector3(0.0, 1.56, -0.38)
	nose.rotation_degrees.x = -90.0
	_visual_root.add_child(nose)

	# Grumpy coal eyes & twig arms
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.055
		es.height = 0.11
		eye.mesh = es
		eye.material_override = mat_coal
		eye.position = Vector3(side * 0.12, 1.64, -0.28)
		_visual_root.add_child(eye)

		var arm: MeshInstance3D = MeshInstance3D.new()
		var ab: BoxMesh = BoxMesh.new()
		ab.size = Vector3(0.46, 0.07, 0.07)
		arm.mesh = ab
		arm.material_override = mat_twig
		arm.position = Vector3(side * 0.56, 1.12, 0.0)
		arm.rotation_degrees.z = side * 24.0
		_visual_root.add_child(arm)

	# Stovepipe top hat
	var brim: MeshInstance3D = MeshInstance3D.new()
	var bc: CylinderMesh = CylinderMesh.new()
	bc.top_radius = 0.34
	bc.bottom_radius = 0.34
	bc.height = 0.06
	brim.mesh = bc
	brim.material_override = mat_coal
	brim.position = Vector3(0.0, 1.84, 0.0)
	_visual_root.add_child(brim)

	var hat: MeshInstance3D = MeshInstance3D.new()
	var hc: CylinderMesh = CylinderMesh.new()
	hc.top_radius = 0.22
	hc.bottom_radius = 0.22
	hc.height = 0.34
	hat.mesh = hc
	hat.material_override = mat_coal
	hat.position = Vector3(0.0, 2.02, 0.0)
	_visual_root.add_child(hat)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.78, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 7.4
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.70
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.72, -0.30)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_snow_override(mat: Material) -> void:
	for mi: MeshInstance3D in _snow_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
