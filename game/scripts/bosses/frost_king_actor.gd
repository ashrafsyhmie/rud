class_name FrostKingActor
extends PumpkinKingActor

## World 5 Boss Actor: Frost King (`docs/ENEMY_DESIGN.md`).
## Intentionally has NO Hurtbox3D so ordinary weapons never damage the boss (FR-04).
## Protected by 4 orbiting Crystalline Ice Shields that shatter as RUD solves valid 4x4 Sudoku placements!

var _orbit_pivot: Node3D
var _ice_shields: Array[MeshInstance3D] = []
var _core_gem: MeshInstance3D
var _active_shields: int = 4


func _process(delta: float) -> void:
	super._process(delta)
	if _anim_mode == "defeated":
		return
	if not reduced_motion:
		if _orbit_pivot != null:
			_orbit_pivot.rotation.y -= delta * 1.28
		if _core_gem != null:
			_core_gem.rotation_degrees.y += delta * 75.0


func update_hp_ratio(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if clamped <= 0.001:
		_active_shields = 0
	else:
		_active_shields = clampi(int(ceil(clamped * 4.0)), 1, 4)

	for i: int in range(_ice_shields.size()):
		if is_instance_valid(_ice_shields[i]):
			_ice_shields[i].visible = (i < _active_shields)


func get_active_ice_shields() -> int:
	return _active_shields


func _build_pumpkin_king_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl_col: CylinderShape3D = CylinderShape3D.new()
	cyl_col.radius = 1.70
	cyl_col.height = 4.2
	col.shape = cyl_col
	col.position = Vector3(0.0, 2.1, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")
	_mat_hit.emission_enabled = true
	_mat_hit.emission = Color("#8CE0FF") * 0.65

	_mat_slam = StandardMaterial3D.new()
	_mat_slam.albedo_color = Color("#FF6B6B")
	_mat_slam.emission_enabled = true
	_mat_slam.emission = Color("#EF8D3A") * 0.55

	var mat_royal_ice: StandardMaterial3D = StandardMaterial3D.new()
	mat_royal_ice.albedo_color = Color("#3F82D8")
	mat_royal_ice.roughness = 0.26
	mat_royal_ice.metallic = 0.25

	var mat_glacier: StandardMaterial3D = StandardMaterial3D.new()
	mat_glacier.albedo_color = Color("#B8F0FF")
	mat_glacier.roughness = 0.22
	mat_glacier.emission_enabled = true
	mat_glacier.emission = Color("#5DD4D6") * 0.32

	var mat_cape: StandardMaterial3D = StandardMaterial3D.new()
	mat_cape.albedo_color = Color("#28467A")
	mat_cape.roughness = 0.78

	var mat_crown: StandardMaterial3D = StandardMaterial3D.new()
	mat_crown.albedo_color = Color("#E8FBFF")
	mat_crown.emission_enabled = true
	mat_crown.emission = Color("#8CE0FF") * 0.70

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#F7C25A")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#F7C25A") * 0.95

	var mat_shield: StandardMaterial3D = StandardMaterial3D.new()
	mat_shield.albedo_color = Color("#8CE0FF")
	mat_shield.roughness = 0.18
	mat_shield.emission_enabled = true
	mat_shield.emission = Color("#5DD4D6") * 0.55

	# Royal frost robe pedestal
	var robe: MeshInstance3D = MeshInstance3D.new()
	var rc: CylinderMesh = CylinderMesh.new()
	rc.top_radius = 1.28
	rc.bottom_radius = 1.68
	rc.height = 1.75
	rc.material = mat_cape
	robe.mesh = rc
	robe.position = Vector3(0.0, 0.88, 0.0)
	_visual_root.add_child(robe)
	_mesh_nodes.append(robe)

	# Broad crystalline armored chest & Frost King head
	var chest: MeshInstance3D = MeshInstance3D.new()
	var cb: BoxMesh = BoxMesh.new()
	cb.size = Vector3(2.45, 1.55, 1.75)
	cb.material = mat_royal_ice
	chest.mesh = cb
	chest.position = Vector3(0.0, 2.22, 0.0)
	_visual_root.add_child(chest)
	_mesh_nodes.append(chest)

	var head: MeshInstance3D = MeshInstance3D.new()
	var hs: SphereMesh = SphereMesh.new()
	hs.radius = 0.92
	hs.height = 1.72
	hs.material = mat_glacier
	head.mesh = hs
	head.position = Vector3(0.0, 3.45, 0.0)
	_visual_root.add_child(head)
	_mesh_nodes.append(head)

	# Jagged Icicle Beard + Shoulder Pauldrons
	var beard: MeshInstance3D = MeshInstance3D.new()
	var bp: PrismMesh = PrismMesh.new()
	bp.size = Vector3(1.10, 0.85, 0.55)
	bp.material = mat_crown
	beard.mesh = bp
	beard.position = Vector3(0.0, 2.78, 0.78)
	beard.rotation_degrees.z = 180.0
	_visual_root.add_child(beard)

	for side: float in [-1.0, 1.0]:
		var pauldron: MeshInstance3D = MeshInstance3D.new()
		var pp: PrismMesh = PrismMesh.new()
		pp.size = Vector3(0.95, 0.95, 1.15)
		pp.material = mat_glacier
		pauldron.mesh = pp
		pauldron.position = Vector3(side * 1.55, 2.85, 0.0)
		pauldron.rotation_degrees.z = -side * 25.0
		_visual_root.add_child(pauldron)
		_mesh_nodes.append(pauldron)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: BoxMesh = BoxMesh.new()
		es.size = Vector3(0.32, 0.16, 0.14)
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.36, 3.56, 0.84)
		eye.rotation_degrees.z = -side * 12.0
		_visual_root.add_child(eye)

	# 5-Spire Crystalline Ice Crown atop Frost King's head
	for i: int in range(5):
		var ang: float = float(i) * (TAU / 5.0)
		var spire: MeshInstance3D = MeshInstance3D.new()
		var sp: PrismMesh = PrismMesh.new()
		sp.size = Vector3(0.30, 0.78 if i % 2 == 0 else 0.56, 0.28)
		spire.mesh = sp
		spire.material_override = mat_crown
		spire.position = Vector3(cos(ang) * 0.58, 4.35, sin(ang) * 0.58)
		_visual_root.add_child(spire)

	# Glowing Golden Core of Wisdom Crystal on chest
	_core_gem = MeshInstance3D.new()
	var gp: PrismMesh = PrismMesh.new()
	gp.size = Vector3(0.68, 0.88, 0.68)
	_core_gem.mesh = gp
	_core_gem.material_override = mat_eye
	_core_gem.position = Vector3(0.0, 2.15, 0.96)
	_visual_root.add_child(_core_gem)

	# 4 Orbiting Hex-Style Crystalline Ice Shields (shatter 4 -> 0 on valid Sudoku placements!)
	_orbit_pivot = Node3D.new()
	_orbit_pivot.position = Vector3(0.0, 2.05, 0.0)
	_visual_root.add_child(_orbit_pivot)

	for i: int in range(4):
		var ang: float = float(i) * (TAU / 4.0)
		var shield_mi: MeshInstance3D = MeshInstance3D.new()
		var sc: CylinderMesh = CylinderMesh.new()
		sc.top_radius = 0.78
		sc.bottom_radius = 0.78
		sc.height = 0.18
		sc.radial_segments = 6
		shield_mi.mesh = sc
		shield_mi.material_override = mat_shield
		shield_mi.position = Vector3(cos(ang) * 2.65, 0.0, sin(ang) * 2.65)
		shield_mi.rotation.y = -ang + PI * 0.5
		shield_mi.rotation_degrees.x = 90.0
		_orbit_pivot.add_child(shield_mi)
		_ice_shields.append(shield_mi)
