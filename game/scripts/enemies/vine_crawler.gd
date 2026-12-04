class_name VineCrawler
extends AngryCarrot

## Forgotten Jungle fast reach enemy (`docs/ENEMY_DESIGN.md`: "Jungle adds vine reach attacks").
## Extends AngryCarrot's 7-state machine with longer vine-whip lunge reach and slithering body motion.

var _segments: Array[MeshInstance3D] = []
var _whip_mesh: MeshInstance3D
var _slither_clock: float = 0.0


func _ready() -> void:
	max_hp = 35
	contact_damage = 12
	xp_reward = 30
	patrol_radius = 3.6
	aggro_range = 8.4
	attack_range = 3.6
	chase_speed = 4.6
	lunge_speed = 9.6
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_slither_clock += delta * (9.0 if state == State.CHASE else 4.5)
	for i: int in range(_segments.size()):
		var seg: MeshInstance3D = _segments[i]
		if is_instance_valid(seg):
			seg.position.x = sin(_slither_clock - float(i) * 1.15) * (0.09 * float(i + 1))

	if _whip_mesh != null:
		if state == State.ATTACK:
			_whip_mesh.scale = Vector3(1.0, 1.0, 2.2)
			_whip_mesh.position = Vector3(0.0, 0.46, -0.82)
		elif state == State.TELEGRAPH:
			_whip_mesh.scale = Vector3(1.15, 1.15, 0.7)
			_whip_mesh.position = Vector3(0.0, 0.56, -0.34)
		else:
			_whip_mesh.scale = Vector3.ONE
			_whip_mesh.position = Vector3(0.0, 0.44, -0.44)

	if _flash_timer > 0.0:
		_apply_vine_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_apply_vine_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_apply_vine_override(null)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.05
	col.shape = cap
	col.position = Vector3(0.0, 0.52, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	var mat_vine: StandardMaterial3D = StandardMaterial3D.new()
	mat_vine.albedo_color = Color("#2E8B47")
	mat_vine.roughness = 0.78

	var mat_vine_dark: StandardMaterial3D = StandardMaterial3D.new()
	mat_vine_dark.albedo_color = Color("#1F6332")
	mat_vine_dark.roughness = 0.82

	var mat_leaf: StandardMaterial3D = StandardMaterial3D.new()
	mat_leaf.albedo_color = Color("#7FC35A")
	mat_leaf.roughness = 0.75

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#F7C25A")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#EF8D3A") * 0.45

	_mat_orange = mat_vine
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FFE066")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#7FC35A") * 0.5

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	# Hidden placeholder so base class never null-derefs
	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Head + 2 trailing vine segments
	var radii: Array[float] = [0.36, 0.29, 0.22]
	var heights: Array[float] = [0.48, 0.36, 0.26]
	var z_offsets: Array[float] = [0.0, 0.44, 0.82]
	for i: int in range(3):
		var seg: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = radii[i]
		sph.height = radii[i] * 1.9
		seg.mesh = sph
		seg.material_override = mat_vine if i % 2 == 0 else mat_vine_dark
		seg.position = Vector3(0.0, heights[i], z_offsets[i])
		_visual_root.add_child(seg)
		_segments.append(seg)

	# Leafy head frill
	var frill: MeshInstance3D = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.32
	cone.bottom_radius = 0.08
	cone.height = 0.30
	frill.mesh = cone
	frill.material_override = mat_leaf
	frill.position = Vector3(0.0, 0.86, 0.04)
	frill.rotation_degrees.x = -20.0
	_visual_root.add_child(frill)

	# Glowing amber eyes
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.075
		es.height = 0.15
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.15, 0.56, -0.30)
		_visual_root.add_child(eye)

	# Forward vine-whip tendril (extends during ATTACK!)
	_whip_mesh = MeshInstance3D.new()
	var whip_box: BoxMesh = BoxMesh.new()
	whip_box.size = Vector3(0.12, 0.10, 0.55)
	_whip_mesh.mesh = whip_box
	_whip_mesh.material_override = mat_leaf
	_whip_mesh.position = Vector3(0.0, 0.44, -0.44)
	_visual_root.add_child(_whip_mesh)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.52, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	# Extended reach vine-whip hitbox
	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.5
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.72
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.50, -0.55)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _apply_vine_override(mat: Material) -> void:
	for i: int in range(_segments.size()):
		var seg: MeshInstance3D = _segments[i]
		if is_instance_valid(seg):
			if mat != null:
				seg.material_override = mat
			else:
				var restore: StandardMaterial3D = StandardMaterial3D.new()
				restore.albedo_color = Color("#2E8B47") if i % 2 == 0 else Color("#1F6332")
				restore.roughness = 0.80
				seg.material_override = restore
