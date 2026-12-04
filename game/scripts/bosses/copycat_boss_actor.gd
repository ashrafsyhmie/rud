class_name CopycatBossActor
extends PumpkinKingActor

## World 6 Finale Boss Actor: The Copycat (`docs/ENEMY_DESIGN.md`).
## Intentionally has NO Hurtbox3D so ordinary weapons never damage the boss (FR-04).
## Surrounded by 4 orbiting Holographic Decoy Illusions that vanish as RUD spots visual differences!

var _orbit_pivot: Node3D
var _illusions: Array[Node3D] = []
var _core_prism: MeshInstance3D
var _active_illusions: int = 4


func _process(delta: float) -> void:
	super._process(delta)
	if _anim_mode == "defeated":
		return
	if not reduced_motion:
		if _orbit_pivot != null:
			_orbit_pivot.rotation.y += delta * 1.45
		if _core_prism != null:
			_core_prism.rotation_degrees.y -= delta * 85.0


func update_hp_ratio(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if clamped <= 0.001:
		_active_illusions = 0
	else:
		_active_illusions = clampi(int(ceil(clamped * 4.0)), 1, 4)

	for i: int in range(_illusions.size()):
		if is_instance_valid(_illusions[i]):
			_illusions[i].visible = (i < _active_illusions)


func get_active_illusions() -> int:
	return _active_illusions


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
	_mat_hit.emission = Color("#F7C25A") * 0.70

	_mat_slam = StandardMaterial3D.new()
	_mat_slam.albedo_color = Color("#FF6B6B")
	_mat_slam.emission_enabled = true
	_mat_slam.emission = Color("#EF8D3A") * 0.60

	var mat_cloak: StandardMaterial3D = StandardMaterial3D.new()
	mat_cloak.albedo_color = Color("#5E359E")
	mat_cloak.roughness = 0.55

	var mat_mirror_half: StandardMaterial3D = StandardMaterial3D.new()
	mat_mirror_half.albedo_color = Color("#9CF4FF")
	mat_mirror_half.roughness = 0.16
	mat_mirror_half.metallic = 0.40
	mat_mirror_half.emission_enabled = true
	mat_mirror_half.emission = Color("#5DD4D6") * 0.35

	var mat_gold_mask: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold_mask.albedo_color = Color("#F7C25A")
	mat_gold_mask.roughness = 0.32
	mat_gold_mask.metallic = 0.30

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#FF5CE1")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#FF5CE1") * 0.90

	var mat_decoy: StandardMaterial3D = StandardMaterial3D.new()
	mat_decoy.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_decoy.albedo_color = Color(0.62, 0.88, 1.0, 0.62)
	mat_decoy.emission_enabled = true
	mat_decoy.emission = Color("#A07BEF") * 0.55

	# Flowing Amethyst Illusionist Cloak
	var cloak: MeshInstance3D = MeshInstance3D.new()
	var cc: CylinderMesh = CylinderMesh.new()
	cc.top_radius = 1.05
	cc.bottom_radius = 1.72
	cc.height = 2.45
	cc.material = mat_cloak
	cloak.mesh = cc
	cloak.position = Vector3(0.0, 1.25, 0.0)
	_visual_root.add_child(cloak)
	_mesh_nodes.append(cloak)

	# Split Trickster Head (amethyst hood + gleaming golden/mirror RUD-parody mask facing +Z)
	var head: MeshInstance3D = MeshInstance3D.new()
	var hs: SphereMesh = SphereMesh.new()
	hs.radius = 1.05
	hs.height = 1.95
	hs.material = mat_cloak
	head.mesh = hs
	head.position = Vector3(0.0, 3.12, 0.0)
	_visual_root.add_child(head)
	_mesh_nodes.append(head)

	# Left & right halves of the split Copycat Mask (+Z front)
	var mask_l: MeshInstance3D = MeshInstance3D.new()
	var ml_box: BoxMesh = BoxMesh.new()
	ml_box.size = Vector3(0.72, 1.18, 0.24)
	mask_l.mesh = ml_box
	mask_l.material_override = mat_gold_mask
	mask_l.position = Vector3(-0.36, 3.12, 0.92)
	_visual_root.add_child(mask_l)

	var mask_r: MeshInstance3D = MeshInstance3D.new()
	mask_r.mesh = ml_box
	mask_r.material_override = mat_mirror_half
	mask_r.position = Vector3(0.36, 3.12, 0.92)
	_visual_root.add_child(mask_r)

	# Twin Jester-Sprout Horns & Glowing Magenta Eyes
	for side: float in [-1.0, 1.0]:
		var horn: MeshInstance3D = MeshInstance3D.new()
		var hp: PrismMesh = PrismMesh.new()
		hp.size = Vector3(0.45, 0.98, 0.36)
		hp.material = mat_mirror_half if side > 0.0 else mat_gold_mask
		horn.mesh = hp
		horn.position = Vector3(side * 0.62, 4.22, 0.0)
		horn.rotation_degrees.z = -side * 28.0
		_visual_root.add_child(horn)
		_mesh_nodes.append(horn)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.16
		es.height = 0.32
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.36, 3.28, 1.06)
		_visual_root.add_child(eye)

	# Final Core of Wisdom Golden Star-Prism on chest
	_core_prism = MeshInstance3D.new()
	var gp: PrismMesh = PrismMesh.new()
	gp.size = Vector3(0.72, 0.92, 0.72)
	_core_prism.mesh = gp
	_core_prism.material_override = mat_gold_mask
	_core_prism.position = Vector3(0.0, 1.92, 1.32)
	_visual_root.add_child(_core_prism)

	# 4 Orbiting Holographic Decoy Clones (vanish 4 -> 0 on each solved visual difference!)
	_orbit_pivot = Node3D.new()
	_orbit_pivot.position = Vector3(0.0, 1.85, 0.0)
	_visual_root.add_child(_orbit_pivot)

	for i: int in range(4):
		var ang: float = float(i) * (TAU / 4.0)
		var decoy_root: Node3D = Node3D.new()
		decoy_root.position = Vector3(cos(ang) * 2.75, 0.0, sin(ang) * 2.75)
		decoy_root.rotation.y = -ang + PI * 0.5
		_orbit_pivot.add_child(decoy_root)

		var d_body: MeshInstance3D = MeshInstance3D.new()
		var ds: SphereMesh = SphereMesh.new()
		ds.radius = 0.48
		ds.height = 1.05
		d_body.mesh = ds
		d_body.material_override = mat_decoy
		decoy_root.add_child(d_body)

		for s: float in [-1.0, 1.0]:
			var d_leaf: MeshInstance3D = MeshInstance3D.new()
			var dp: PrismMesh = PrismMesh.new()
			dp.size = Vector3(0.18, 0.30, 0.12)
			d_leaf.mesh = dp
			d_leaf.material_override = mat_decoy
			d_leaf.position = Vector3(s * 0.14, 0.62, 0.0)
			d_leaf.rotation_degrees.z = -s * 22.0
			decoy_root.add_child(d_leaf)

		_illusions.append(decoy_root)
