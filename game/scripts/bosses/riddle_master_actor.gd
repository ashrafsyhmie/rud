class_name RiddleMasterActor
extends PumpkinKingActor

## World 3 Boss Actor: Ancient Desert Riddle Master (`docs/ENEMY_DESIGN.md`).
## Intentionally has NO Hurtbox3D so ordinary weapons never damage the boss (FR-04).
## Orbits 3 mystical Riddle Seals that illuminate emerald-gold as RUD solves logic puzzles!

var _orbit_pivot: Node3D
var _crown_mesh: MeshInstance3D
var _seal_meshes: Array[MeshInstance3D] = []
var _mat_seal_locked: StandardMaterial3D
var _mat_seal_solved: StandardMaterial3D
var _hover_clock: float = 0.0
var _solved_seals: int = 0


func _process(delta: float) -> void:
	super._process(delta)
	if _anim_mode == "defeated":
		return
	if not reduced_motion:
		_hover_clock += delta * 2.4
		if _anim_timer <= 0.0:
			_visual_root.position.y = sin(_hover_clock) * 0.22
		if _crown_mesh != null:
			_crown_mesh.rotation_degrees.y += delta * 42.0
		if _orbit_pivot != null:
			_orbit_pivot.rotation.y += delta * (1.1 + float(_solved_seals) * 0.45)


func update_hp_ratio(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if clamped >= 0.72:
		_solved_seals = 0
	elif clamped >= 0.40:
		_solved_seals = 1
	elif clamped > 0.001:
		_solved_seals = 2
	else:
		_solved_seals = 3

	for i: int in range(_seal_meshes.size()):
		if is_instance_valid(_seal_meshes[i]):
			_seal_meshes[i].material_override = _mat_seal_solved if i < _solved_seals else _mat_seal_locked


func get_solved_seal_count() -> int:
	return _solved_seals


func _build_pumpkin_king_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl_col: CylinderShape3D = CylinderShape3D.new()
	cyl_col.radius = 1.55
	cyl_col.height = 4.2
	col.shape = cyl_col
	col.position = Vector3(0.0, 2.1, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")
	_mat_hit.emission_enabled = true
	_mat_hit.emission = Color("#F7C25A") * 0.6

	_mat_slam = StandardMaterial3D.new()
	_mat_slam.albedo_color = Color("#FF6B6B")
	_mat_slam.emission_enabled = true
	_mat_slam.emission = Color("#EF8D3A") * 0.5

	var mat_robe: StandardMaterial3D = StandardMaterial3D.new()
	mat_robe.albedo_color = Color("#583C85")
	mat_robe.roughness = 0.78

	var mat_gold: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold.albedo_color = Color("#F7C25A")
	mat_gold.roughness = 0.42
	mat_gold.emission_enabled = true
	mat_gold.emission = Color("#EF8D3A") * 0.25

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#5DD4D6")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#5DD4D6") * 0.95

	_mat_seal_locked = StandardMaterial3D.new()
	_mat_seal_locked.albedo_color = Color("#A07BEF")
	_mat_seal_locked.emission_enabled = true
	_mat_seal_locked.emission = Color("#A07BEF") * 0.55

	_mat_seal_solved = StandardMaterial3D.new()
	_mat_seal_solved.albedo_color = Color("#7FC35A")
	_mat_seal_solved.emission_enabled = true
	_mat_seal_solved.emission = Color("#F7C25A") * 0.75

	# Levitating royal-amethyst sage robe cone
	var robe: MeshInstance3D = MeshInstance3D.new()
	var rc: CylinderMesh = CylinderMesh.new()
	rc.top_radius = 0.65
	rc.bottom_radius = 1.45
	rc.height = 2.65
	rc.radial_segments = 12
	rc.material = mat_robe
	robe.mesh = rc
	robe.position = Vector3(0.0, 1.55, 0.0)
	_visual_root.add_child(robe)
	_mesh_nodes.append(robe)

	# Golden shoulder collar
	var collar: MeshInstance3D = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.75
	tor.outer_radius = 1.10
	collar.mesh = tor
	collar.material_override = mat_gold
	collar.position = Vector3(0.0, 2.72, 0.0)
	_visual_root.add_child(collar)

	# Hooded dark head + glowing mystic cyan eyes facing +Z
	var hood: MeshInstance3D = MeshInstance3D.new()
	var hs: SphereMesh = SphereMesh.new()
	hs.radius = 0.72
	hs.height = 1.38
	hs.material = mat_robe
	hood.mesh = hs
	hood.position = Vector3(0.0, 3.22, 0.0)
	_visual_root.add_child(hood)
	_mesh_nodes.append(hood)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var eb: BoxMesh = BoxMesh.new()
		eb.size = Vector3(0.28, 0.14, 0.12)
		eye.mesh = eb
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.28, 3.28, 0.66)
		eye.rotation_degrees.z = -side * 12.0
		_visual_root.add_child(eye)

	# Floating golden pyramid crown
	_crown_mesh = MeshInstance3D.new()
	var pyr: CylinderMesh = CylinderMesh.new()
	pyr.top_radius = 0.02
	pyr.bottom_radius = 0.78
	pyr.height = 1.05
	pyr.radial_segments = 4
	_crown_mesh.mesh = pyr
	_crown_mesh.material_override = mat_gold
	_crown_mesh.position = Vector3(0.0, 4.45, 0.0)
	_visual_root.add_child(_crown_mesh)

	# 3 Orbiting Riddle Seals (turn emerald-gold as puzzles are solved!)
	_orbit_pivot = Node3D.new()
	_orbit_pivot.position = Vector3(0.0, 2.25, 0.0)
	_visual_root.add_child(_orbit_pivot)

	for i: int in range(3):
		var ang: float = float(i) * (TAU / 3.0)
		var seal: MeshInstance3D = MeshInstance3D.new()
		var sb: BoxMesh = BoxMesh.new()
		sb.size = Vector3(0.68, 0.68, 0.68)
		seal.mesh = sb
		seal.material_override = _mat_seal_locked
		seal.position = Vector3(cos(ang) * 2.55, sin(ang) * 0.25, sin(ang) * 2.55)
		seal.rotation_degrees = Vector3(35.0, float(i * 45), 35.0)
		_orbit_pivot.add_child(seal)
		_seal_meshes.append(seal)
