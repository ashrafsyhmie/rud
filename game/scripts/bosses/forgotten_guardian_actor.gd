class_name ForgottenGuardianActor
extends PumpkinKingActor

## World 2 Boss Actor: Ancient Mossy Stone Totem Guardian (`docs/ENEMY_DESIGN.md`).
## Intentionally has NO Hurtbox3D so ordinary weapons never damage the boss (FR-04).
## Orbits 4 floating stone armor shields that break away one-by-one as RUD solves Number Patterns!

const ROCK_TORSO_PATH: String = "res://assets/models/environment/rock_6.glb"
const ROCK_PLATE_PATH: String = "res://assets/models/environment/rock_1.glb"
const CROWN_BUSH_PATH: String = "res://assets/models/environment/bush_3.glb"

var _orbit_pivot: Node3D
var _armor_plates: Array[Node3D] = []
var _core_gem: MeshInstance3D
var _mat_jade_stone: StandardMaterial3D
var _orbit_angle: float = 0.0
var _active_plates: int = 4

const GUARDIAN_BASE_SCALE: float = 1.32


func _process(delta: float) -> void:
	super._process(delta)
	if _visual_root != null:
		if _anim_mode == "hurt" or _anim_mode == "slam":
			_visual_root.scale = Vector3.ONE * GUARDIAN_BASE_SCALE
		else:
			_visual_root.scale *= GUARDIAN_BASE_SCALE
		if _anim_mode == "idle" and _anim_timer <= 0.0 and _mat_jade_stone != null:
			_set_mesh_override(_mat_jade_stone)
	if _orbit_pivot != null and _anim_mode != "defeated":
		var spin_rate: float = 0.35 if reduced_motion else 1.25
		_orbit_angle += delta * spin_rate
		_orbit_pivot.rotation.y = _orbit_angle
	if _core_gem != null and not reduced_motion:
		_core_gem.rotation_degrees.y += delta * 65.0


func reset_visuals() -> void:
	super.reset_visuals()
	if _visual_root != null:
		_visual_root.scale = Vector3.ONE * GUARDIAN_BASE_SCALE
	if _mat_jade_stone != null:
		_set_mesh_override(_mat_jade_stone)


func update_hp_ratio(ratio: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	if clamped <= 0.001:
		_active_plates = 0
	else:
		_active_plates = clampi(int(ceil(clamped * 4.0)), 1, 4)

	for i: int in range(_armor_plates.size()):
		if is_instance_valid(_armor_plates[i]):
			_armor_plates[i].visible = (i < _active_plates)


func get_active_armor_plates() -> int:
	return _active_plates


func _build_pumpkin_king_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl_col: CylinderShape3D = CylinderShape3D.new()
	cyl_col.radius = 1.55
	cyl_col.height = 3.6
	col.shape = cyl_col
	col.position = Vector3(0.0, 1.8, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")
	_mat_hit.emission_enabled = true
	_mat_hit.emission = Color("#5DD4D6") * 0.55

	_mat_slam = StandardMaterial3D.new()
	_mat_slam.albedo_color = Color("#FF6B6B")
	_mat_slam.emission_enabled = true
	_mat_slam.emission = Color("#EF8D3A") * 0.45

	_mat_jade_stone = StandardMaterial3D.new()
	_mat_jade_stone.albedo_color = Color("#465B57")
	_mat_jade_stone.roughness = 0.88

	var mat_stone: StandardMaterial3D = _mat_jade_stone

	var mat_moss: StandardMaterial3D = StandardMaterial3D.new()
	mat_moss.albedo_color = Color("#3D9662")
	mat_moss.roughness = 0.80

	var mat_rune: StandardMaterial3D = StandardMaterial3D.new()
	mat_rune.albedo_color = Color("#5DD4D6")
	mat_rune.emission_enabled = true
	mat_rune.emission = Color("#5DD4D6") * 0.95

	var mat_gold_core: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold_core.albedo_color = Color("#F7C25A")
	mat_gold_core.emission_enabled = true
	mat_gold_core.emission = Color("#F7C25A") * 0.88

	# Lower & upper ancient stone totem tiers
	if ResourceLoader.exists(ROCK_TORSO_PATH):
		var rock_scene: PackedScene = load(ROCK_TORSO_PATH) as PackedScene
		if rock_scene != null:
			var base_stone: Node3D = rock_scene.instantiate() as Node3D
			base_stone.scale = Vector3(0.82, 0.58, 0.78)
			base_stone.position = Vector3(0.0, 0.0, 0.0)
			_visual_root.add_child(base_stone)
			_collect_meshes(base_stone)

			var head_stone: Node3D = rock_scene.instantiate() as Node3D
			head_stone.scale = Vector3(0.66, 0.52, 0.64)
			head_stone.position = Vector3(0.0, 1.72, 0.0)
			head_stone.rotation_degrees.y = 180.0
			_visual_root.add_child(head_stone)
			_collect_meshes(head_stone)
	else:
		var totem_box: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(2.3, 3.2, 2.0)
		totem_box.mesh = bm
		totem_box.material_override = mat_stone
		totem_box.position = Vector3(0.0, 1.6, 0.0)
		_visual_root.add_child(totem_box)
		_mesh_nodes.append(totem_box)

	# Leafy jungle canopy crown atop the totem
	if ResourceLoader.exists(CROWN_BUSH_PATH):
		var bush_scene: PackedScene = load(CROWN_BUSH_PATH) as PackedScene
		if bush_scene != null:
			var crown: Node3D = bush_scene.instantiate() as Node3D
			crown.scale = Vector3(1.15, 0.75, 1.15)
			crown.position = Vector3(0.0, 3.10, 0.0)
			_visual_root.add_child(crown)

	# Glowing Core of Wisdom fragment embedded in the chest cavity
	_core_gem = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.65, 0.85, 0.65)
	_core_gem.mesh = prism
	_core_gem.material_override = mat_gold_core
	_core_gem.position = Vector3(0.0, 1.55, 0.95)
	_visual_root.add_child(_core_gem)

	# Glowing cyan ancient rune eyes & carved brow facing +Z (arena entrance)
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var ebox: BoxMesh = BoxMesh.new()
		ebox.size = Vector3(0.32, 0.16, 0.12)
		eye.mesh = ebox
		eye.material_override = mat_rune
		eye.position = Vector3(side * 0.44, 2.52, 0.98)
		eye.rotation_degrees.z = side * 12.0
		_visual_root.add_child(eye)

		var arm: MeshInstance3D = MeshInstance3D.new()
		var abox: BoxMesh = BoxMesh.new()
		abox.size = Vector3(0.58, 1.42, 0.58)
		arm.mesh = abox
		arm.material_override = mat_moss
		arm.position = Vector3(side * 1.55, 1.65, 0.15)
		_visual_root.add_child(arm)

		# Glowing cyan rune collar trim on each stone shoulder
		var collar: MeshInstance3D = MeshInstance3D.new()
		var cbox: BoxMesh = BoxMesh.new()
		cbox.size = Vector3(0.66, 0.14, 0.66)
		collar.mesh = cbox
		collar.material_override = mat_rune
		collar.position = Vector3(side * 1.55, 2.32, 0.15)
		_visual_root.add_child(collar)

	# Apply rich jade-slate tint to the stone totem torso meshes right away
	_set_mesh_override(_mat_jade_stone)
	_visual_root.scale = Vector3.ONE * GUARDIAN_BASE_SCALE

	# 4 Orbiting Stone Armor Shields (shed one-by-one as patterns are solved!)
	_orbit_pivot = Node3D.new()
	_orbit_pivot.position = Vector3(0.0, 1.55, 0.0)
	_visual_root.add_child(_orbit_pivot)

	var plate_scene: PackedScene = load(ROCK_PLATE_PATH) if ResourceLoader.exists(ROCK_PLATE_PATH) else null
	for i: int in range(4):
		var holder: Node3D = Node3D.new()
		var ang: float = float(i) * (TAU / 4.0)
		holder.position = Vector3(cos(ang) * 2.35, sin(float(i) * 1.4) * 0.18, sin(ang) * 2.35)
		holder.rotation.y = -ang + PI * 0.5
		_orbit_pivot.add_child(holder)

		if plate_scene != null:
			var rock_shield: Node3D = plate_scene.instantiate() as Node3D
			rock_shield.scale = Vector3(0.30, 1.65, 0.55)
			rock_shield.rotation_degrees.x = 90.0
			holder.add_child(rock_shield)
		else:
			var p_mesh: MeshInstance3D = MeshInstance3D.new()
			var p_box: BoxMesh = BoxMesh.new()
			p_box.size = Vector3(0.95, 1.20, 0.24)
			p_mesh.mesh = p_box
			p_mesh.material_override = mat_stone
			holder.add_child(p_mesh)

		var rune_pip: MeshInstance3D = MeshInstance3D.new()
		var pip_box: BoxMesh = BoxMesh.new()
		pip_box.size = Vector3(0.24, 0.24, 0.28)
		rune_pip.mesh = pip_box
		rune_pip.material_override = mat_rune
		rune_pip.position = Vector3(0.0, 0.25, 0.0)
		holder.add_child(rune_pip)

		_armor_plates.append(holder)
