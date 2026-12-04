class_name NatureTestScene
extends BackyardSlice

## Playable 3D Showcase & Test Scene built on "Nature by 3Donimus" (scaled 10x to ~48m x 42m).
## Places all RUD vertical-slice assets and interactive sandbox stations on the GLB terrain:
##   - Player RUD + Wooden Sword
##   - Sandbox Test Row: Training Dummy, Instant Level-Up XP Crystal, Hazard Test Shroom
##   - 3 Patrolling Angry Carrots across meadow clearings
##   - Garden Arch Checkpoint
##   - Pumpkin King Boss Arena (Arithmetic Challenges + Visual Retaliations)
##   - Glowing Exit Portal Gate

signal bonus_xp_pedestal_triggered(xp_amount: int)
signal test_hazard_touched(damage_amount: int)

const ENV_SCALE: float = 10.0

@export var nature_glb_scene: PackedScene

var _xp_cooldown: float = 0.0
var _hazard_cooldown: float = 0.0
var _turntables: Array[Node3D] = []


func _ready() -> void:
	_spawn_point = Vector3(6.0, 0.65, 11.0)
	_checkpoint_pos = _spawn_point
	super._ready()


func _physics_process(delta: float) -> void:
	if _xp_cooldown > 0.0:
		_xp_cooldown = maxf(0.0, _xp_cooldown - delta)
	if _hazard_cooldown > 0.0:
		_hazard_cooldown = maxf(0.0, _hazard_cooldown - delta)

	for turntable: Node3D in _turntables:
		if is_instance_valid(turntable):
			turntable.rotate_y(0.75 * delta)

	# Safety net if player hops off the edge of the floating 3Donimus island
	if player != null and player.global_position.y < -5.5:
		respawn_player_at_checkpoint()


func _build_backyard_geometry() -> void:
	_instantiate_nature_glb_with_trimesh_collision()
	_build_sandbox_test_stations()
	_build_checkpoint_and_exit_on_terrain()


func _instantiate_nature_glb_with_trimesh_collision() -> void:
	var packed: PackedScene = nature_glb_scene
	if packed == null and ResourceLoader.exists("res://assets/models/nature_by_3donimus.glb"):
		packed = load("res://assets/models/nature_by_3donimus.glb") as PackedScene
	if packed == null:
		return

	var nature_root: Node3D = packed.instantiate() as Node3D
	nature_root.name = "NatureBy3Donimus"
	nature_root.scale = Vector3.ONE * ENV_SCALE
	add_child(nature_root)

	# Build an unscaled StaticBody3D ConcavePolygonShape3D from all solid surfaces
	# (excluding surface 7 which is the high floating white cloud).
	var mesh_inst: MeshInstance3D = _find_first_mesh_instance(nature_root)
	if mesh_inst != null and mesh_inst.mesh is ArrayMesh:
		var arr_mesh: ArrayMesh = mesh_inst.mesh as ArrayMesh
		var faces: PackedVector3Array = PackedVector3Array()
		for s: int in range(arr_mesh.get_surface_count()):
			if s == 7:
				continue # Skip floating cloud surface
			var surf_arrays: Array = arr_mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = surf_arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = surf_arrays[Mesh.ARRAY_INDEX]
			if indices.size() >= 3:
				for idx: int in indices:
					faces.append(verts[idx] * ENV_SCALE)
			else:
				for v: Vector3 in verts:
					faces.append(v * ENV_SCALE)

		if faces.size() >= 3:
			var terrain_body: StaticBody3D = StaticBody3D.new()
			terrain_body.name = "NatureTerrainCollider"
			terrain_body.collision_layer = 1
			var col_shape: CollisionShape3D = CollisionShape3D.new()
			var concave: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
			concave.set_faces(faces)
			col_shape.shape = concave
			terrain_body.add_child(col_shape)
			add_child(terrain_body)


func _build_sandbox_test_stations() -> void:
	# Welcome signpost near spawn
	_make_signpost(
		Vector3(5.6, 1.85, 9.2),
		"3Donimus Nature Test Scene\n• West: Avocado & Kabocha Model Turntables\n• East: Dummy, XP Crystal & Shroom\n• North: Carrots, Avocado Bruisers & Kabocha Boss!"
	)

	_build_model_turntables()

	# 1. Training Dummy (test sword swings & Big Bonk upgrade scaling)
	var dummy: TrainingDummy = TrainingDummy.new()
	dummy.name = "TrainingDummy"
	dummy.position = Vector3(9.2, 0.20, 9.8)
	add_child(dummy)

	# 2. Instant Level-Up XP Crystal Pedestal (touch to test 2-Card Upgrade Draft UI anytime)
	var xp_pedestal: Node3D = Node3D.new()
	xp_pedestal.name = "XpTestPedestal"
	xp_pedestal.position = Vector3(11.6, 0.22, 9.8)
	add_child(xp_pedestal)

	var mat_gold: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold.albedo_color = Color("#F7C25A")
	mat_gold.emission_enabled = true
	mat_gold.emission = Color("#E9B949") * 0.5

	var crystal_mesh: MeshInstance3D = MeshInstance3D.new()
	var prism: PrismMesh = PrismMesh.new()
	prism.size = Vector3(0.65, 1.05, 0.65)
	crystal_mesh.mesh = prism
	crystal_mesh.material_override = mat_gold
	crystal_mesh.position = Vector3(0.0, 0.65, 0.0)
	xp_pedestal.add_child(crystal_mesh)

	var xp_area: Area3D = Area3D.new()
	xp_area.collision_layer = 16
	xp_area.collision_mask = 2
	var xp_col: CollisionShape3D = CollisionShape3D.new()
	var xp_sphere: SphereShape3D = SphereShape3D.new()
	xp_sphere.radius = 0.85
	xp_col.shape = xp_sphere
	xp_col.position = Vector3(0.0, 0.65, 0.0)
	xp_area.add_child(xp_col)
	xp_area.body_entered.connect(_on_xp_crystal_touched)
	xp_pedestal.add_child(xp_area)

	_make_signpost(Vector3(11.6, 1.95, 9.8), "XP Crystal (+60 XP)\nTouch to Test 2-Card Upgrade UI")

	# 3. Hazard Test Shroom (touch to test Heart HUD damage & Safety Shield block)
	var shroom_root: Node3D = Node3D.new()
	shroom_root.name = "HazardTestShroom"
	shroom_root.position = Vector3(14.0, 0.18, 9.8)
	add_child(shroom_root)

	var mat_cap: StandardMaterial3D = _mat(Color("#C94A38"))
	var mat_stem: StandardMaterial3D = _mat(Color("#FFF1D6"))

	var stem: MeshInstance3D = MeshInstance3D.new()
	var stem_cyl: CylinderMesh = CylinderMesh.new()
	stem_cyl.top_radius = 0.16
	stem_cyl.bottom_radius = 0.20
	stem_cyl.height = 0.48
	stem.mesh = stem_cyl
	stem.material_override = mat_stem
	stem.position = Vector3(0.0, 0.24, 0.0)
	shroom_root.add_child(stem)

	var cap: MeshInstance3D = MeshInstance3D.new()
	var cap_sphere: SphereMesh = SphereMesh.new()
	cap_sphere.radius = 0.45
	cap_sphere.height = 0.48
	cap.mesh = cap_sphere
	cap.material_override = mat_cap
	cap.position = Vector3(0.0, 0.56, 0.0)
	shroom_root.add_child(cap)

	var haz_area: Area3D = Area3D.new()
	haz_area.collision_layer = 16
	haz_area.collision_mask = 2
	var haz_col: CollisionShape3D = CollisionShape3D.new()
	var haz_sphere: SphereShape3D = SphereShape3D.new()
	haz_sphere.radius = 0.75
	haz_col.shape = haz_sphere
	haz_col.position = Vector3(0.0, 0.45, 0.0)
	haz_area.add_child(haz_col)
	haz_area.body_entered.connect(_on_hazard_shroom_touched)
	shroom_root.add_child(haz_area)

	_make_signpost(Vector3(14.0, 1.85, 9.8), "Spiky Shroom (-20 HP)\nTouch to Test Hearts & Shield")


func _build_checkpoint_and_exit_on_terrain() -> void:
	var mat_fence: StandardMaterial3D = _mat(Color("#8B6242"))
	var mat_gold: StandardMaterial3D = _mat(Color("#E9B949"))

	# Garden Arch Checkpoint at (2.0, -0.09, -4.8) before the northern Boss Clearing
	var cp_base: Vector3 = Vector3(2.0, -0.09, -4.8)
	_add_wall(cp_base + Vector3(-2.6, 1.5, 0.0), Vector3(0.45, 3.0, 0.45), mat_fence)
	_add_wall(cp_base + Vector3(2.6, 1.5, 0.0), Vector3(0.45, 3.0, 0.45), mat_fence)

	var arch_top: MeshInstance3D = MeshInstance3D.new()
	var arch_box: BoxMesh = BoxMesh.new()
	arch_box.size = Vector3(5.8, 0.42, 0.55)
	arch_top.mesh = arch_box
	arch_top.material_override = mat_gold
	arch_top.position = cp_base + Vector3(0.0, 3.1, 0.0)
	add_child(arch_top)
	_make_signpost(cp_base + Vector3(0.0, 3.85, 0.0), "Checkpoint Arch")

	var cp_area: Area3D = Area3D.new()
	cp_area.collision_layer = 16
	cp_area.collision_mask = 2
	cp_area.position = cp_base + Vector3(0.0, 1.2, 0.0)
	var cp_col: CollisionShape3D = CollisionShape3D.new()
	var cp_box: BoxShape3D = BoxShape3D.new()
	cp_box.size = Vector3(5.2, 2.5, 1.6)
	cp_col.shape = cp_box
	cp_area.add_child(cp_col)
	cp_area.body_entered.connect(_on_nature_checkpoint_entered)
	add_child(cp_area)

	# Exit Portal Gate at (12.0, -0.50, -10.8) east of Pumpkin King Arena
	var exit_base: Vector3 = Vector3(12.0, -0.50, -10.8)
	_exit_mat_locked = _mat(Color("#654B38"))
	_exit_mat_open = StandardMaterial3D.new()
	_exit_mat_open.albedo_color = Color("#7BC043")
	_exit_mat_open.emission_enabled = true
	_exit_mat_open.emission = Color("#7BC043") * 0.55

	_exit_gate_mesh = MeshInstance3D.new()
	var portal_box: BoxMesh = BoxMesh.new()
	portal_box.size = Vector3(3.0, 3.0, 0.45)
	_exit_gate_mesh.mesh = portal_box
	_exit_gate_mesh.material_override = _exit_mat_locked
	_exit_gate_mesh.position = exit_base + Vector3(0.0, 1.5, 0.0)
	add_child(_exit_gate_mesh)
	_make_signpost(exit_base + Vector3(0.0, 3.45, 0.0), "World Exit Gate\n(Unlocks After Defeating Pumpkin King)")

	var exit_area: Area3D = Area3D.new()
	exit_area.collision_layer = 16
	exit_area.collision_mask = 2
	exit_area.position = exit_base + Vector3(0.0, 1.5, 0.0)
	var exit_col: CollisionShape3D = CollisionShape3D.new()
	var exit_shape: BoxShape3D = BoxShape3D.new()
	exit_shape.size = Vector3(3.4, 3.0, 2.0)
	exit_col.shape = exit_shape
	exit_area.add_child(exit_col)
	exit_area.body_entered.connect(_on_exit_entered)
	add_child(exit_area)


func _spawn_actors() -> void:
	if player_scene != null:
		player = player_scene.instantiate() as PlayerRud
	if player == null:
		player = PlayerRud.new()
	player.position = _spawn_point
	add_child(player)

	var carrot_positions: Array[Vector3] = [
		Vector3(4.0, 0.65, 5.0),
		Vector3(-2.0, 0.25, -0.8),
		Vector3(-7.0, 0.70, 1.2),
	]
	for pos: Vector3 in carrot_positions:
		var carrot: AngryCarrot = (carrot_scene.instantiate() as AngryCarrot) if carrot_scene != null else AngryCarrot.new()
		carrot.position = pos
		carrot.target_player = player
		add_child(carrot)

	var avocado_positions: Array[Vector3] = [
		Vector3(8.5, 0.55, 4.2),
		Vector3(-2.5, 0.35, -5.2),
	]
	for apos: Vector3 in avocado_positions:
		var avo: AvocadoBruiser = (avocado_scene.instantiate() as AvocadoBruiser) if avocado_scene != null else AvocadoBruiser.new()
		avo.position = apos
		avo.target_player = player
		add_child(avo)

	boss_controller = (boss_arena_scene.instantiate() as BossEncounterController) if boss_arena_scene != null else BossEncounterController.new()
	boss_controller.position = Vector3(4.0, -0.15, -10.8)
	add_child(boss_controller)
	_make_signpost(Vector3(4.0, 3.55, -13.4), "Pumpkin King Boss Arena\nStep Into Stone Ring for Math Combat!")


func _on_nature_checkpoint_entered(body: Node3D) -> void:
	if body is PlayerRud and not _checkpoint_activated:
		_checkpoint_activated = true
		_checkpoint_pos = Vector3(2.0, 0.35, -4.8)
		checkpoint_reached.emit("Checkpoint Saved! Step into Pumpkin King's stone ring ahead.")


func _on_xp_crystal_touched(body: Node3D) -> void:
	if body is PlayerRud and _xp_cooldown <= 0.0:
		_xp_cooldown = 1.5
		bonus_xp_pedestal_triggered.emit(60)


func _on_hazard_shroom_touched(body: Node3D) -> void:
	if body is PlayerRud and _hazard_cooldown <= 0.0:
		_hazard_cooldown = 1.0
		test_hazard_touched.emit(20)


func _make_signpost(pos: Vector3, text: String) -> void:
	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.font_size = 32
	lbl.outline_size = 8
	lbl.modulate = Color("#FFF8E6")
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = pos
	add_child(lbl)


func _build_model_turntables() -> void:
	var mat_pedestal: StandardMaterial3D = _mat(Color("#8D857B"))
	var items: Array[Dictionary] = [
		{
			"name": "RudCapeShowcase",
			"path": "res://assets/models/rud_character.glb",
			"pos": Vector3(4.6, 0.22, 13.4),
			"scale": 1.0,
			"offset_y": 0.0,
			"label": "RUD v1 (Adventurer Cape)\nart/blender/rud_character.blend",
			"label_y": 1.85,
		},
		{
			"name": "RudClassicShowcase",
			"path": "res://assets/models/rud_classic.glb",
			"pos": Vector3(7.4, 0.22, 13.4),
			"scale": 1.0,
			"offset_y": 0.0,
			"label": "RUD Classic (Active Player!)\nart/blender/rud_classic.blend",
			"label_y": 1.85,
		},
		{
			"name": "AvocadoShowcase",
			"path": "res://assets/models/avocado_by_sugamo.glb",
			"pos": Vector3(2.8, 0.22, 11.4),
			"scale": 3.2,
			"offset_y": 0.23 * 3.2,
			"label": "Avocado Bruiser (sugamo)\n45 HP | 15 ATK | +35 XP",
			"label_y": 2.05,
		},
		{
			"name": "KabochaShowcase",
			"path": "res://assets/models/kabocha_by_sugamo.glb",
			"pos": Vector3(-0.2, 0.22, 11.4),
			"scale": 1.35,
			"offset_y": 0.66 * 1.35,
			"label": "Kabocha Pumpkin King (sugamo)\nBoss Model (Full 2.15x Size in Arena North!)",
			"label_y": 2.65,
		},
	]

	for entry: Dictionary in items:
		var base_pos: Vector3 = entry["pos"] as Vector3
		var ped: MeshInstance3D = MeshInstance3D.new()
		ped.name = str(entry["name"]) + "Pedestal"
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.85
		cyl.bottom_radius = 0.95
		cyl.height = 0.22
		ped.mesh = cyl
		ped.material_override = mat_pedestal
		ped.position = base_pos + Vector3(0.0, 0.11, 0.0)
		add_child(ped)

		var pivot: Node3D = Node3D.new()
		pivot.name = str(entry["name"])
		pivot.position = base_pos + Vector3(0.0, 0.22, 0.0)
		add_child(pivot)

		var model_path: String = str(entry["path"])
		if ResourceLoader.exists(model_path):
			var packed: PackedScene = load(model_path) as PackedScene
			if packed != null:
				var inst: Node3D = packed.instantiate() as Node3D
				var s: float = float(entry["scale"])
				inst.scale = Vector3.ONE * s
				inst.position = Vector3(0.0, float(entry["offset_y"]), 0.0)
				pivot.add_child(inst)

		_turntables.append(pivot)
		_make_signpost(base_pos + Vector3(0.0, float(entry["label_y"]), 0.0), str(entry["label"]))


func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var found: MeshInstance3D = _find_first_mesh_instance(child)
		if found != null:
			return found
	return null
