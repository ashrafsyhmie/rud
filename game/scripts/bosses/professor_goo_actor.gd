class_name ProfessorGooActor
extends PumpkinKingActor

## World 4 Boss Actor: Mad Scientist Professor Goo (`docs/ENEMY_DESIGN.md`).
## Intentionally has NO Hurtbox3D so ordinary weapons never damage the boss (FR-04).
## Surrounded by 4 orbiting glass containment shields that lower as RUD completes science experiments!

var _orbit_pivot: Node3D
var _shields: Array[MeshInstance3D] = []
var _core_flask: MeshInstance3D
var _active_shields: int = 4


func _process(delta: float) -> void:
	super._process(delta)
	if _anim_mode == "defeated":
		return
	if not reduced_motion:
		if _orbit_pivot != null:
			_orbit_pivot.rotation.y += delta * 1.35
		if _core_flask != null:
			_core_flask.rotation_degrees.y += delta * 80.0


func update_hp_ratio(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if clamped <= 0.001:
		_active_shields = 0
	else:
		_active_shields = clampi(int(ceil(clamped * 4.0)), 1, 4)

	for i: int in range(_shields.size()):
		if is_instance_valid(_shields[i]):
			_shields[i].visible = (i < _active_shields)


func get_active_containment_shields() -> int:
	return _active_shields


func _build_pumpkin_king_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl_col: CylinderShape3D = CylinderShape3D.new()
	cyl_col.radius = 1.65
	cyl_col.height = 4.0
	col.shape = cyl_col
	col.position = Vector3(0.0, 2.0, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")
	_mat_hit.emission_enabled = true
	_mat_hit.emission = Color("#5DD4D6") * 0.6

	_mat_slam = StandardMaterial3D.new()
	_mat_slam.albedo_color = Color("#FF6B6B")
	_mat_slam.emission_enabled = true
	_mat_slam.emission = Color("#EF8D3A") * 0.5

	var mat_goo: StandardMaterial3D = StandardMaterial3D.new()
	mat_goo.albedo_color = Color("#6CE03A")
	mat_goo.roughness = 0.28
	mat_goo.emission_enabled = true
	mat_goo.emission = Color("#50B825") * 0.30

	var mat_coat: StandardMaterial3D = StandardMaterial3D.new()
	mat_coat.albedo_color = Color("#F5F9FC")
	mat_coat.roughness = 0.78

	var mat_goggle_rim: StandardMaterial3D = StandardMaterial3D.new()
	mat_goggle_rim.albedo_color = Color("#F7C25A")
	mat_goggle_rim.roughness = 0.42

	var mat_lens: StandardMaterial3D = StandardMaterial3D.new()
	mat_lens.albedo_color = Color("#5DD4D6")
	mat_lens.emission_enabled = true
	mat_lens.emission = Color("#5DD4D6") * 0.85

	var mat_shield: StandardMaterial3D = StandardMaterial3D.new()
	mat_shield.albedo_color = Color("#A07BEF")
	mat_shield.roughness = 0.22
	mat_shield.emission_enabled = true
	mat_shield.emission = Color("#5BA8FF") * 0.45

	var mat_core: StandardMaterial3D = StandardMaterial3D.new()
	mat_core.albedo_color = Color("#F7C25A")
	mat_core.emission_enabled = true
	mat_core.emission = Color("#F7C25A") * 0.85

	# White lab-coat lower pedestal base
	var base: MeshInstance3D = MeshInstance3D.new()
	var bc: CylinderMesh = CylinderMesh.new()
	bc.top_radius = 1.25
	bc.bottom_radius = 1.55
	bc.height = 1.55
	bc.material = mat_coat
	base.mesh = bc
	base.position = Vector3(0.0, 0.80, 0.0)
	_visual_root.add_child(base)
	_mesh_nodes.append(base)

	# Giant bubbling Professor Goo slime head/torso
	var torso: MeshInstance3D = MeshInstance3D.new()
	var ts: SphereMesh = SphereMesh.new()
	ts.radius = 1.38
	ts.height = 2.45
	ts.material = mat_goo
	torso.mesh = ts
	torso.position = Vector3(0.0, 2.38, 0.0)
	_visual_root.add_child(torso)
	_mesh_nodes.append(torso)

	# Wild bubbling slime hair tufts on top
	for off: Vector3 in [Vector3(-0.65, 3.65, 0.0), Vector3(0.0, 3.85, -0.1), Vector3(0.65, 3.65, 0.0)]:
		var tuft: MeshInstance3D = MeshInstance3D.new()
		var t_sph: SphereMesh = SphereMesh.new()
		t_sph.radius = 0.42
		t_sph.height = 0.82
		t_sph.material = mat_goo
		tuft.mesh = t_sph
		tuft.position = off
		_visual_root.add_child(tuft)
		_mesh_nodes.append(tuft)

	# Oversized golden scientist goggles facing +Z
	for side: float in [-1.0, 1.0]:
		var rim: MeshInstance3D = MeshInstance3D.new()
		var rc: CylinderMesh = CylinderMesh.new()
		rc.top_radius = 0.42
		rc.bottom_radius = 0.42
		rc.height = 0.20
		rim.mesh = rc
		rim.material_override = mat_goggle_rim
		rim.position = Vector3(side * 0.48, 2.68, 1.18)
		rim.rotation_degrees.x = 90.0
		_visual_root.add_child(rim)

		var lens: MeshInstance3D = MeshInstance3D.new()
		var lc: CylinderMesh = CylinderMesh.new()
		lc.top_radius = 0.30
		lc.bottom_radius = 0.30
		lc.height = 0.24
		lens.mesh = lc
		lens.material_override = mat_lens
		lens.position = Vector3(side * 0.48, 2.68, 1.19)
		lens.rotation_degrees.x = 90.0
		_visual_root.add_child(lens)

	# Glowing Core of Wisdom flask embedded on the chest
	_core_flask = MeshInstance3D.new()
	var pr: PrismMesh = PrismMesh.new()
	pr.size = Vector3(0.65, 0.85, 0.65)
	_core_flask.mesh = pr
	_core_flask.material_override = mat_core
	_core_flask.position = Vector3(0.0, 1.48, 1.32)
	_visual_root.add_child(_core_flask)

	# 4 Orbiting Glass Containment Shield Panels (drop 4 -> 0 as experiments succeed!)
	_orbit_pivot = Node3D.new()
	_orbit_pivot.position = Vector3(0.0, 1.95, 0.0)
	_visual_root.add_child(_orbit_pivot)

	for i: int in range(4):
		var ang: float = float(i) * (TAU / 4.0)
		var panel: MeshInstance3D = MeshInstance3D.new()
		var pb: BoxMesh = BoxMesh.new()
		pb.size = Vector3(1.15, 1.65, 0.16)
		panel.mesh = pb
		panel.material_override = mat_shield
		panel.position = Vector3(cos(ang) * 2.55, 0.0, sin(ang) * 2.55)
		panel.rotation.y = -ang + PI * 0.5
		_orbit_pivot.add_child(panel)
		_shields.append(panel)
