class_name LostTempleSlice
extends BackyardSlice

## World 3 — Lost Temple handcrafted level (`docs/WORLD_DESIGN.md`):
## Sun-Gate Spawn -> Sandstone Bridge over Sand Chasm -> Readable Rune Floor Traps ->
## Treasure Hall (Sand Crawler, Puzzle Mimic, Floating Eye, Temple Sentinels) ->
## Pyramid Arch Checkpoint -> Riddle Master Sanctuary -> Golden Exit Portal.

signal temple_hazard_touched(damage: int)

@export var mimic_scene: PackedScene
@export var eye_scene: PackedScene

var _hazard_cooldown: float = 0.0


func _ready() -> void:
	_spawn_point = Vector3(0.0, 0.25, 15.8)
	_checkpoint_pos = _spawn_point
	_build_lighting_and_sky()
	_build_backyard_geometry()
	_spawn_actors()


func _process(delta: float) -> void:
	if _hazard_cooldown > 0.0:
		_hazard_cooldown = maxf(0.0, _hazard_cooldown - delta)


func _build_lighting_and_sky() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#E6A96E")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF0D4")
	env.ambient_light_energy = 0.50
	env.fog_enabled = true
	env.fog_light_color = Color("#E8B986")
	env.fog_density = 0.0055
	env_node.environment = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFE3A8")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-38.0, 42.0, 0.0)
	add_child(sun)


func _build_backyard_geometry() -> void:
	var mat_sand: StandardMaterial3D = _mat(Color("#D8B478"))
	var mat_stone: StandardMaterial3D = _mat(Color("#A88454"))
	var mat_dark_stone: StandardMaterial3D = _mat(Color("#7A5A3A"))
	var mat_carpet: StandardMaterial3D = _mat(Color("#694696"))
	var mat_quicksand: StandardMaterial3D = _mat(Color("#C9924A"))
	var mat_gold: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold.albedo_color = Color("#F7C25A")
	mat_gold.roughness = 0.42
	mat_gold.emission_enabled = true
	mat_gold.emission = Color("#EF8D3A") * 0.25

	# South terrace (Z = +23.5..+6.2) & North sanctuary courtyard (Z = +1.4..-36.5)
	_add_slab(Vector3(0.0, -0.5, 14.85), Vector3(30.0, 1.0, 17.3), mat_sand)
	_add_slab(Vector3(0.0, -0.5, -17.55), Vector3(30.0, 1.0, 37.9), mat_sand)

	# Sunken golden sand chasm between Z = +1.4 and Z = +6.2
	_add_slab(Vector3(0.0, -1.15, 3.8), Vector3(30.0, 0.5, 5.2), mat_dark_stone)
	var chasm_mesh: MeshInstance3D = MeshInstance3D.new()
	var cm: BoxMesh = BoxMesh.new()
	cm.size = Vector3(29.4, 0.30, 4.8)
	chasm_mesh.mesh = cm
	chasm_mesh.material_override = mat_quicksand
	chasm_mesh.position = Vector3(0.0, -0.55, 3.8)
	add_child(chasm_mesh)

	_add_invisible_blocker(Vector3(-9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))
	_add_invisible_blocker(Vector3(9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))

	# Wide sandstone & purple-runner bridge spanning the chasm
	_add_wall(Vector3(0.0, -0.05, 3.8), Vector3(6.0, 0.30, 6.0), mat_stone)
	var bridge_runner: MeshInstance3D = MeshInstance3D.new()
	var br_box: BoxMesh = BoxMesh.new()
	br_box.size = Vector3(2.8, 0.06, 5.8)
	bridge_runner.mesh = br_box
	bridge_runner.material_override = mat_carpet
	bridge_runner.position = Vector3(0.0, 0.12, 3.8)
	add_child(bridge_runner)

	# Perimeter carved sandstone temple walls
	_add_wall(Vector3(-14.6, 1.6, -7.5), Vector3(1.0, 3.2, 62.0), mat_stone)
	_add_wall(Vector3(14.6, 1.6, -7.5), Vector3(1.0, 3.2, 62.0), mat_stone)
	_add_wall(Vector3(0.0, 1.6, 23.2), Vector3(30.0, 3.2, 1.0), mat_stone)
	_add_wall(Vector3(0.0, 1.6, -36.5), Vector3(30.0, 3.2, 1.0), mat_stone)

	# Royal amethyst-and-gold temple carpet strips guiding RUD northward
	for z_seg: Array in [[11.4, 7.6], [-5.2, 11.4]]:
		var rug: MeshInstance3D = MeshInstance3D.new()
		var rbox: BoxMesh = BoxMesh.new()
		rbox.size = Vector3(2.8, 0.04, float(z_seg[1]))
		rug.mesh = rbox
		rug.material_override = mat_carpet
		rug.position = Vector3(0.0, 0.02, float(z_seg[0]))
		add_child(rug)

	# Twin rows of monumental sandstone temple columns with golden capitals
	for col_z: float in [15.5, 9.0, -1.0, -7.5, -18.5, -27.5]:
		for side: float in [-1.0, 1.0]:
			var px: float = side * 9.8
			_add_wall(Vector3(px, 2.3, col_z), Vector3(1.4, 4.6, 1.4), mat_stone)
			var cap: MeshInstance3D = MeshInstance3D.new()
			var cb: BoxMesh = BoxMesh.new()
			cb.size = Vector3(1.85, 0.42, 1.85)
			cap.mesh = cb
			cap.material_override = mat_gold
			cap.position = Vector3(px, 4.78, col_z)
			add_child(cap)

	# Readable Temple Hazards: 2 Glowing Coral-Amethyst Spike Rune Floor Traps
	_build_rune_trap(Vector3(-5.0, 0.02, -2.0), 1.95)
	_build_rune_trap(Vector3(5.0, 0.02, -7.2), 1.95)

	_populate_temple_props()

	# Pyramid Colonnade Checkpoint Archway at Z = -12.5
	_add_wall(Vector3(-3.8, 2.0, -12.5), Vector3(1.0, 4.0, 1.0), mat_stone)
	_add_wall(Vector3(3.8, 2.0, -12.5), Vector3(1.0, 4.0, 1.0), mat_stone)
	_add_wall(Vector3(0.0, 4.25, -12.5), Vector3(8.8, 0.72, 1.15), mat_stone)

	var gold_lintel: MeshInstance3D = MeshInstance3D.new()
	var gl_box: BoxMesh = BoxMesh.new()
	gl_box.size = Vector3(3.4, 0.30, 1.24)
	gold_lintel.mesh = gl_box
	gold_lintel.material_override = mat_gold
	gold_lintel.position = Vector3(0.0, 4.25, -12.5)
	add_child(gold_lintel)

	var cp_area: Area3D = Area3D.new()
	cp_area.collision_layer = 16
	cp_area.collision_mask = 2
	cp_area.position = Vector3(0.0, 1.2, -12.5)
	var cp_col: CollisionShape3D = CollisionShape3D.new()
	var cp_box: BoxShape3D = BoxShape3D.new()
	cp_box.size = Vector3(7.0, 2.6, 1.6)
	cp_col.shape = cp_box
	cp_area.add_child(cp_col)
	cp_area.body_entered.connect(_on_temple_checkpoint_entered)
	add_child(cp_area)

	# Golden Sun-Portal Exit Gate behind Riddle Master Arena at Z = -33.2
	_add_wall(Vector3(-2.5, 2.0, -33.2), Vector3(0.85, 4.0, 0.85), mat_stone)
	_add_wall(Vector3(2.5, 2.0, -33.2), Vector3(0.85, 4.0, 0.85), mat_stone)

	_exit_mat_locked = _mat(Color("#65503A"))
	_exit_mat_open = StandardMaterial3D.new()
	_exit_mat_open.albedo_color = Color("#F7C25A")
	_exit_mat_open.emission_enabled = true
	_exit_mat_open.emission = Color("#F7C25A") * 0.75

	_exit_gate_mesh = MeshInstance3D.new()
	var portal_box: BoxMesh = BoxMesh.new()
	portal_box.size = Vector3(4.0, 3.6, 0.45)
	_exit_gate_mesh.mesh = portal_box
	_exit_gate_mesh.material_override = _exit_mat_locked
	_exit_gate_mesh.position = Vector3(0.0, 1.8, -33.2)
	add_child(_exit_gate_mesh)

	var exit_area: Area3D = Area3D.new()
	exit_area.collision_layer = 16
	exit_area.collision_mask = 2
	exit_area.position = Vector3(0.0, 1.6, -32.6)
	var exit_col: CollisionShape3D = CollisionShape3D.new()
	var exit_shape: BoxShape3D = BoxShape3D.new()
	exit_shape.size = Vector3(4.2, 3.2, 2.2)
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

	# 1. Sand Crawler scurrying south of the sandstone bridge
	var crawler: AngryCarrot = (carrot_scene.instantiate() as AngryCarrot) if carrot_scene != null else SandCrawler.new()
	crawler.position = Vector3(-1.9, 0.15, 9.4)
	crawler.target_player = player
	add_child(crawler)

	# 2. Floating Eye hovering near the bridge approach & inner hall
	for eye_pos: Vector3 in [Vector3(2.3, 0.15, 8.8), Vector3(-2.4, 0.15, -5.6)]:
		var eye: AngryCarrot = (eye_scene.instantiate() as AngryCarrot) if eye_scene != null else FloatingEye.new()
		eye.position = eye_pos
		eye.target_player = player
		add_child(eye)

	# 3. Puzzle Mimic lurking beside the mosaic carpet
	var mimic: AngryCarrot = (mimic_scene.instantiate() as AngryCarrot) if mimic_scene != null else PuzzleMimic.new()
	mimic.position = Vector3(2.2, 0.15, -1.6)
	mimic.target_player = player
	add_child(mimic)

	# 4. Two Heavy Temple Sentinels guarding the Pyramid Checkpoint Gate
	for sent_pos: Vector3 in [Vector3(-2.2, 0.15, -9.8), Vector3(2.2, 0.15, -9.8)]:
		var sentinel: AngryCarrot = (avocado_scene.instantiate() as AngryCarrot) if avocado_scene != null else TempleSentinel.new()
		sentinel.position = sent_pos
		sentinel.target_player = player
		add_child(sentinel)

	if boss_arena_scene != null:
		boss_controller = boss_arena_scene.instantiate() as BossEncounterController
	if boss_controller == null:
		boss_controller = BossEncounterController.new()
		if ResourceLoader.exists("res://resources/worlds/lost_temple.tres"):
			boss_controller.world_config = load("res://resources/worlds/lost_temple.tres") as WorldConfigData
	boss_controller.position = Vector3(0.0, 0.0, -23.0)
	add_child(boss_controller)


func _on_temple_checkpoint_entered(body: Node3D) -> void:
	if body is PlayerRud and not _checkpoint_activated:
		_checkpoint_activated = true
		_checkpoint_pos = Vector3(0.0, 0.25, -12.5)
		checkpoint_reached.emit("Temple Sanctuary Checkpoint Saved! Step into the golden ring to challenge the Riddle Master (Logic & Memory)!")


func _build_rune_trap(center: Vector3, radius: float) -> void:
	var pad: MeshInstance3D = MeshInstance3D.new()
	var pb: BoxMesh = BoxMesh.new()
	pb.size = Vector3(radius * 1.9, 0.10, radius * 1.9)
	pad.mesh = pb
	var warn_mat: StandardMaterial3D = StandardMaterial3D.new()
	warn_mat.albedo_color = Color("#FF6B6B")
	warn_mat.emission_enabled = true
	warn_mat.emission = Color("#EF8D3A") * 0.45
	pad.material_override = warn_mat
	pad.position = center
	add_child(pad)

	var spike_mat: StandardMaterial3D = StandardMaterial3D.new()
	spike_mat.albedo_color = Color("#A07BEF")
	spike_mat.emission_enabled = true
	spike_mat.emission = Color("#A07BEF") * 0.55

	for off: Vector3 in [Vector3(-0.7, 0.35, -0.7), Vector3(0.7, 0.35, -0.7), Vector3(-0.7, 0.35, 0.7), Vector3(0.7, 0.35, 0.7), Vector3(0.0, 0.45, 0.0)]:
		var sp: MeshInstance3D = MeshInstance3D.new()
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.24
		cone.height = 0.72
		cone.radial_segments = 6
		sp.mesh = cone
		sp.material_override = spike_mat
		sp.position = center + off
		add_child(sp)

	var area: Area3D = Area3D.new()
	area.collision_layer = 16
	area.collision_mask = 2
	area.position = center + Vector3(0.0, 0.6, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var c_box: BoxShape3D = BoxShape3D.new()
	c_box.size = Vector3(radius * 1.7, 1.2, radius * 1.7)
	col.shape = c_box
	area.add_child(col)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerRud and _hazard_cooldown <= 0.0:
			_hazard_cooldown = 1.1
			temple_hazard_touched.emit(10)
	)
	add_child(area)


func _add_slab(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	col.shape = box
	col.position = pos
	body.add_child(col)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	body.add_child(mi)
	add_child(body)


func _add_invisible_blocker(pos: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	add_child(body)


func _populate_temple_props() -> void:
	# Desert boulders, oasis shrubs, and monumental desert peaks outside the walls
	var props: Array[Array] = [
		["rock_2.glb", Vector3(-6.4, -0.35, 4.4), 0.68, 25.0, 1.0],
		["rock_3.glb", Vector3(6.6, -0.35, 3.2), 0.62, -55.0, 1.0],
		["rock_5.glb", Vector3(-11.8, 0.0, 13.0), 0.85, 40.0, 1.0],
		["rock_6.glb", Vector3(11.8, 0.0, 12.5), 0.65, -35.0, 1.0],
		["rock_4.glb", Vector3(-11.6, 0.0, -4.5), 0.85, 85.0, 0.95],
		["rock_2.glb", Vector3(11.6, 0.0, -4.8), 0.62, -110.0, 0.95],
		["rock_3.glb", Vector3(-11.2, 0.0, -23.0), 0.72, 15.0, 1.0],
		["rock_5.glb", Vector3(11.2, 0.0, -23.0), 0.78, -65.0, 1.0],
		["bush_1.glb", Vector3(-6.2, 0.0, 15.5), 0.80, 10.0, 0.55],
		["bush_2.glb", Vector3(6.2, 0.0, 15.5), 0.80, -35.0, 0.55],
		["plant_4.glb", Vector3(-6.8, 0.0, 8.8), 1.05, 40.0, 0.0],
		["plant_4.glb", Vector3(6.8, 0.0, 8.8), 1.05, -25.0, 0.0],
		["mounting_1.glb", Vector3(-23.0, -0.5, -48.0), 1.65, 18.0, 0.0],
		["mounting_3.glb", Vector3(0.0, -0.5, -52.0), 1.55, 0.0, 0.0],
		["mounting_2.glb", Vector3(24.0, -0.5, -48.0), 1.65, -22.0, 0.0],
	]
	for p: Array in props:
		_place_env_prop(str(p[0]), p[1] as Vector3, float(p[2]), float(p[3]), float(p[4]))
