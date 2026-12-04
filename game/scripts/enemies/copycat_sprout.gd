class_name CopycatSprout
extends AngryCarrot

## Illusion Forest armored imp wearing a carved fake RUD disguise (`docs/WORLD_DESIGN.md`: Copycat Sprout).
## Reduces incoming weapon damage by 8 flat armor and rewards +65 XP!

var _bark_meshes: Array[MeshInstance3D] = []
var _mat_bark: StandardMaterial3D


func _ready() -> void:
	max_hp = 78
	contact_damage = 20
	xp_reward = 65
	armor_reduction = 8
	patrol_radius = 2.8
	aggro_range = 8.0
	attack_range = 2.7
	chase_speed = 3.3
	lunge_speed = 8.0
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return
	if _flash_timer > 0.0:
		_set_bark_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_bark_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_bark_override(_mat_bark)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.54
	cap.height = 1.50
	col.shape = cap
	col.position = Vector3(0.0, 0.76, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_bark = StandardMaterial3D.new()
	_mat_bark.albedo_color = Color("#5A3E78")
	_mat_bark.roughness = 0.68

	var mat_mask: StandardMaterial3D = StandardMaterial3D.new()
	mat_mask.albedo_color = Color("#E8C858")
	mat_mask.roughness = 0.55

	var mat_leaf: StandardMaterial3D = StandardMaterial3D.new()
	mat_leaf.albedo_color = Color("#5CF2D6")
	mat_leaf.emission_enabled = true
	mat_leaf.emission = Color("#4E9F6E") * 0.45

	var mat_white: StandardMaterial3D = StandardMaterial3D.new()
	mat_white.albedo_color = Color("#FFFDF8")

	var mat_ink: StandardMaterial3D = StandardMaterial3D.new()
	mat_ink.albedo_color = Color("#241830")

	_mat_orange = _mat_bark
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Chunky twilight-bark body
	var body: MeshInstance3D = MeshInstance3D.new()
	var bs: SphereMesh = SphereMesh.new()
	bs.radius = 0.54
	bs.height = 1.18
	body.mesh = bs
	body.material_override = _mat_bark
	body.position = Vector3(0.0, 0.68, 0.0)
	_visual_root.add_child(body)
	_bark_meshes.append(body)

	# Carved wooden fake-RUD face mask on front (-Z)
	var mask_plate: MeshInstance3D = MeshInstance3D.new()
	var mb: BoxMesh = BoxMesh.new()
	mb.size = Vector3(0.76, 0.84, 0.16)
	mask_plate.mesh = mb
	mask_plate.material_override = mat_mask
	mask_plate.position = Vector3(0.0, 0.78, -0.48)
	_visual_root.add_child(mask_plate)

	# Asymmetric googly RUD eyes + single goofy bucktooth on mask!
	for eye_spec: Array in [[-0.17, 0.88, 0.12], [0.17, 0.86, 0.09]]:
		var ew: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = float(eye_spec[2])
		es.height = float(eye_spec[2]) * 1.6
		ew.mesh = es
		ew.material_override = mat_white
		ew.position = Vector3(float(eye_spec[0]), float(eye_spec[1]), -0.56)
		_visual_root.add_child(ew)

		var ep: MeshInstance3D = MeshInstance3D.new()
		var ps: SphereMesh = SphereMesh.new()
		ps.radius = 0.045
		ps.height = 0.09
		ep.mesh = ps
		ep.material_override = mat_ink
		ep.position = Vector3(float(eye_spec[0]), float(eye_spec[1]), -0.63)
		_visual_root.add_child(ep)

	var tooth: MeshInstance3D = MeshInstance3D.new()
	var tb: BoxMesh = BoxMesh.new()
	tb.size = Vector3(0.11, 0.13, 0.08)
	tooth.mesh = tb
	tooth.material_override = mat_white
	tooth.position = Vector3(0.0, 0.56, -0.57)
	_visual_root.add_child(tooth)

	# Twin crooked glowing leaf sprouts on top of head
	for side: float in [-1.0, 1.0]:
		var leaf: MeshInstance3D = MeshInstance3D.new()
		var lp: PrismMesh = PrismMesh.new()
		lp.size = Vector3(0.22, 0.36, 0.14)
		leaf.mesh = lp
		leaf.material_override = mat_leaf
		leaf.position = Vector3(side * 0.18, 1.38, 0.0)
		leaf.rotation_degrees.z = -side * 26.0
		_visual_root.add_child(leaf)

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
	_hitbox.knockback_strength = 8.8
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.74
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.72, -0.34)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_bark_override(mat: Material) -> void:
	for mi: MeshInstance3D in _bark_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
