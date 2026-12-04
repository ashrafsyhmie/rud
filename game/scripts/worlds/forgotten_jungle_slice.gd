class_name ForgottenJungleSlice
extends BackyardSlice

## World 2 — Forgotten Jungle handcrafted level (`docs/WORLD_DESIGN.md`):
## Jungle Ruin Spawn -> River & Log Bridge -> Readable Spore Pools -> Ruin Courtyard
## (Vine Crawlers & Armored Stone Minion) -> Mossy Ruin Checkpoint -> Forgotten Guardian Arena -> Temple Exit Gate.

signal jungle_hazard_touched(damage: int)

@export var mushroom_scene: PackedScene
@export var goblin_scene: PackedScene

var _hazard_cooldown: float = 0.0


func _ready() -> void:
	_spawn_point = Vector3(0.0, 0.25, 15.5)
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
	env.background_color = Color("#54B5AC")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#E4F7EC")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("#6EC7BC")
	env.fog_density = 0.0065
	env_node.environment = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFEAB8")
	sun.light_energy = 0.86
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-44.0, -34.0, 0.0)
	add_child(sun)


func _build_backyard_geometry() -> void:
	var mat_turf: StandardMaterial3D = _mat(Color("#3F8A4F"))
	var mat_cliff: StandardMaterial3D = _mat(Color("#54645C"))
	var mat_ruin: StandardMaterial3D = _mat(Color("#778079"))
	var mat_bridge: StandardMaterial3D = _mat(Color("#7C5638"))
	var mat_water: StandardMaterial3D = StandardMaterial3D.new()
	mat_water.albedo_color = Color("#39BFC9")
	mat_water.roughness = 0.25
	mat_water.emission_enabled = true
	mat_water.emission = Color("#2FA4B0") * 0.18

	var mat_rune: StandardMaterial3D = StandardMaterial3D.new()
	mat_rune.albedo_color = Color("#5DD4D6")
	mat_rune.emission_enabled = true
	mat_rune.emission = Color("#5DD4D6") * 0.72

	# South bank (Spawn side: Z = +23.5 down to +5.8) and North bank (Z = +1.2 down to -36.5)
	_add_ground_slab(Vector3(0.0, -0.5, 14.65), Vector3(30.0, 1.0, 17.7), mat_turf)
	_add_ground_slab(Vector3(0.0, -0.5, -17.65), Vector3(30.0, 1.0, 37.7), mat_turf)

	# Sub-river bed & turquoise jungle stream channel between Z = +1.2 and Z = +5.8
	_add_ground_slab(Vector3(0.0, -1.15, 3.5), Vector3(30.0, 0.5, 5.2), mat_cliff)
	var river_mesh: MeshInstance3D = MeshInstance3D.new()
	var r_box: BoxMesh = BoxMesh.new()
	r_box.size = Vector3(29.4, 0.35, 4.8)
	river_mesh.mesh = r_box
	river_mesh.material_override = mat_water
	river_mesh.position = Vector3(0.0, -0.45, 3.5)
	add_child(river_mesh)

	# Invisible safety rails along the deep outer river banks (leaving the 5.8m central bridge open!)
	_add_invisible_blocker(Vector3(-9.2, 0.8, 3.5), Vector3(12.2, 2.2, 4.6))
	_add_invisible_blocker(Vector3(9.2, 0.8, 3.5), Vector3(12.2, 2.2, 4.6))

	# Wide walkable Fallen-Log & Mossy Stone Bridge spanning Z = +0.6..+6.4
	_add_wall(Vector3(0.0, -0.05, 3.5), Vector3(5.8, 0.32, 6.2), mat_bridge)
	_place_env_prop("log_1.glb", Vector3(-2.65, 0.08, 3.5), 1.15, 0.0, 0.0)
	_place_env_prop("log_1.glb", Vector3(2.65, 0.08, 3.5), 1.15, 180.0, 0.0)

	# Perimeter ancient stone canyon walls
	_add_wall(Vector3(-14.6, 1.4, -7.5), Vector3(0.9, 2.8, 62.0), mat_cliff)
	_add_wall(Vector3(14.6, 1.4, -7.5), Vector3(0.9, 2.8, 62.0), mat_cliff)
	_add_wall(Vector3(0.0, 1.4, 23.2), Vector3(30.0, 2.8, 0.9), mat_cliff)
	_add_wall(Vector3(0.0, 1.4, -36.2), Vector3(30.0, 2.8, 0.9), mat_cliff)

	# Spawn Jungle Ruin Obelisks framing RUD's arrival
	for side: float in [-1.0, 1.0]:
		_add_wall(Vector3(side * 4.5, 1.5, 17.2), Vector3(1.1, 3.0, 1.1), mat_ruin)
		var rune_cap: MeshInstance3D = MeshInstance3D.new()
		var rc_box: BoxMesh = BoxMesh.new()
		rc_box.size = Vector3(0.55, 0.55, 0.55)
		rune_cap.mesh = rc_box
		rune_cap.material_override = mat_rune
		rune_cap.position = Vector3(side * 4.5, 3.25, 17.2)
		rune_cap.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		add_child(rune_cap)

	# Winding mossy stone slab causeway (`rock_1.glb`) from Spawn (+14.5) to Guardian Arena (-20.0)
	for i: int in range(16):
		var z_step: float = 14.2 - float(i) * 2.15
		if absf(z_step - 3.5) < 2.2:
			continue # Bridge planks cover river crossing
		var x_curve: float = sin(float(i) * 0.72) * 0.85
		_place_env_prop("rock_1.glb", Vector3(x_curve, 0.0, z_step), 0.46, float(i * 43))

	# Readable Jungle Hazards: 2 Glowing Purple Spore Pools flanking the ruin courtyard
	_build_spore_hazard(Vector3(-4.8, 0.02, -2.2), 2.05)
	_build_spore_hazard(Vector3(4.9, 0.02, -6.8), 2.05)

	_populate_jungle_props()

	# Mossy Ruin Temple Archway & Checkpoint Trigger at Z = -12.0
	_add_wall(Vector3(-3.6, 1.85, -12.0), Vector3(0.85, 3.7, 0.85), mat_ruin)
	_add_wall(Vector3(3.6, 1.85, -12.0), Vector3(0.85, 3.7, 0.85), mat_ruin)
	_add_wall(Vector3(0.0, 3.9, -12.0), Vector3(8.4, 0.65, 1.05), mat_ruin)

	var arch_gem: MeshInstance3D = MeshInstance3D.new()
	var ag_box: BoxMesh = BoxMesh.new()
	ag_box.size = Vector3(2.8, 0.28, 1.15)
	arch_gem.mesh = ag_box
	arch_gem.material_override = mat_rune
	arch_gem.position = Vector3(0.0, 3.9, -12.0)
	add_child(arch_gem)

	var cp_area: Area3D = Area3D.new()
	cp_area.collision_layer = 16
	cp_area.collision_mask = 2
	cp_area.position = Vector3(0.0, 1.2, -12.0)
	var cp_col: CollisionShape3D = CollisionShape3D.new()
	var cp_box: BoxShape3D = BoxShape3D.new()
	cp_box.size = Vector3(6.8, 2.6, 1.6)
	cp_col.shape = cp_box
	cp_area.add_child(cp_col)
	cp_area.body_entered.connect(_on_jungle_checkpoint_entered)
	add_child(cp_area)

	# Lost Temple Exit Portal behind Forgotten Guardian Arena at Z = -32.8
	_add_wall(Vector3(-2.4, 1.9, -32.8), Vector3(0.75, 3.8, 0.75), mat_ruin)
	_add_wall(Vector3(2.4, 1.9, -32.8), Vector3(0.75, 3.8, 0.75), mat_ruin)

	_exit_mat_locked = _mat(Color("#4E5852"))
	_exit_mat_open = StandardMaterial3D.new()
	_exit_mat_open.albedo_color = Color("#5DD4D6")
	_exit_mat_open.emission_enabled = true
	_exit_mat_open.emission = Color("#5DD4D6") * 0.65

	_exit_gate_mesh = MeshInstance3D.new()
	var portal_box: BoxMesh = BoxMesh.new()
	portal_box.size = Vector3(3.8, 3.4, 0.45)
	_exit_gate_mesh.mesh = portal_box
	_exit_gate_mesh.material_override = _exit_mat_locked
	_exit_gate_mesh.position = Vector3(0.0, 1.7, -32.8)
	add_child(_exit_gate_mesh)

	var exit_area: Area3D = Area3D.new()
	exit_area.collision_layer = 16
	exit_area.collision_mask = 2
	exit_area.position = Vector3(0.0, 1.6, -32.2)
	var exit_col: CollisionShape3D = CollisionShape3D.new()
	var exit_shape: BoxShape3D = BoxShape3D.new()
	exit_shape.size = Vector3(4.0, 3.2, 2.2)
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

	# 2 Jungle Vine Crawlers along the exploration route
	var crawler_positions: Array[Vector3] = [
		Vector3(-1.6, 0.15, 9.2),
		Vector3(-2.1, 0.15, -6.2),
	]
	for pos: Vector3 in crawler_positions:
		var crawler: AngryCarrot = (carrot_scene.instantiate() as AngryCarrot) if carrot_scene != null else VineCrawler.new()
		crawler.position = pos
		crawler.target_player = player
		add_child(crawler)

	# 1 Goofy Coconut Goblin darting near the bridge approach
	var goblin: AngryCarrot = (goblin_scene.instantiate() as AngryCarrot) if goblin_scene != null else CoconutGoblin.new()
	goblin.position = Vector3(2.4, 0.15, 8.6)
	goblin.target_player = player
	add_child(goblin)

	# 1 Hopping Wild Mushroom guarding the mid-courtyard near the spore pools
	var mush: AngryCarrot = (mushroom_scene.instantiate() as AngryCarrot) if mushroom_scene != null else WildMushroom.new()
	mush.position = Vector3(1.9, 0.15, -1.4)
	mush.target_player = player
	add_child(mush)

	# 2 Armored Stone Minions guarding the inner temple archway
	for sm_pos: Vector3 in [Vector3(1.8, 0.15, -8.8), Vector3(-2.4, 0.15, -9.8)]:
		var golem: AngryCarrot = (avocado_scene.instantiate() as AngryCarrot) if avocado_scene != null else StoneMinion.new()
		golem.position = sm_pos
		golem.target_player = player
		add_child(golem)

	if boss_arena_scene != null:
		boss_controller = boss_arena_scene.instantiate() as BossEncounterController
	if boss_controller == null:
		boss_controller = BossEncounterController.new()
		if ResourceLoader.exists("res://resources/worlds/forgotten_jungle.tres"):
			boss_controller.world_config = load("res://resources/worlds/forgotten_jungle.tres") as WorldConfigData
	boss_controller.position = Vector3(0.0, 0.0, -22.5)
	add_child(boss_controller)


func _on_jungle_checkpoint_entered(body: Node3D) -> void:
	if body is PlayerRud and not _checkpoint_activated:
		_checkpoint_activated = true
		_checkpoint_pos = Vector3(0.0, 0.25, -12.0)
		checkpoint_reached.emit("Jungle Ruin Checkpoint Saved! Enter the rune ring to face the Forgotten Guardian (Number Patterns)!")


func _build_spore_hazard(center: Vector3, radius: float) -> void:
	var outer_ring: MeshInstance3D = MeshInstance3D.new()
	var r_cyl: CylinderMesh = CylinderMesh.new()
	r_cyl.top_radius = radius
	r_cyl.bottom_radius = radius + 0.12
	r_cyl.height = 0.08
	outer_ring.mesh = r_cyl
	var warn_mat: StandardMaterial3D = StandardMaterial3D.new()
	warn_mat.albedo_color = Color("#FF6B6B")
	warn_mat.emission_enabled = true
	warn_mat.emission = Color("#FF6B6B") * 0.35
	outer_ring.material_override = warn_mat
	outer_ring.position = center
	add_child(outer_ring)

	var inner_pool: MeshInstance3D = MeshInstance3D.new()
	var p_cyl: CylinderMesh = CylinderMesh.new()
	p_cyl.top_radius = radius - 0.22
	p_cyl.bottom_radius = radius - 0.22
	p_cyl.height = 0.11
	inner_pool.mesh = p_cyl
	var spore_mat: StandardMaterial3D = StandardMaterial3D.new()
	spore_mat.albedo_color = Color("#A07BEF")
	spore_mat.emission_enabled = true
	spore_mat.emission = Color("#A07BEF") * 0.55
	inner_pool.material_override = spore_mat
	inner_pool.position = center + Vector3(0.0, 0.02, 0.0)
	add_child(inner_pool)

	_place_env_prop("plant_7.glb", center + Vector3(0.0, 0.05, 0.0), 0.95, 25.0, 0.0)

	var area: Area3D = Area3D.new()
	area.collision_layer = 16
	area.collision_mask = 2
	area.position = center + Vector3(0.0, 0.5, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var c_shape: CylinderShape3D = CylinderShape3D.new()
	c_shape.radius = radius - 0.15
	c_shape.height = 1.2
	col.shape = c_shape
	area.add_child(col)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerRud and _hazard_cooldown <= 0.0:
			_hazard_cooldown = 1.1
			jungle_hazard_touched.emit(8)
	)
	add_child(area)


func _add_ground_slab(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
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


func _populate_jungle_props() -> void:
	# Dense multi-canopy jungle trees lining both riverbanks & temple ruins
	var trees: Array[Array] = [
		["tree_1.glb", Vector3(-10.8, 0.0, 17.5), 0.85, 20.0, 0.65],
		["tree_3.glb", Vector3(10.6, 0.0, 17.0), 0.88, -45.0, 0.70],
		["tree_2.glb", Vector3(-11.2, 0.0, 9.0), 0.92, 75.0, 0.65],
		["tree_1.glb", Vector3(11.2, 0.0, 8.8), 0.86, -110.0, 0.65],
		["tree_3.glb", Vector3(-11.0, 0.0, -3.5), 0.95, 35.0, 0.70],
		["tree_2.glb", Vector3(11.0, 0.0, -4.0), 0.92, -65.0, 0.65],
		["tree_1.glb", Vector3(-10.4, 0.0, -14.5), 0.90, 140.0, 0.65],
		["tree_3.glb", Vector3(10.4, 0.0, -14.5), 0.92, -20.0, 0.70],
		["tree_2.glb", Vector3(-10.2, 0.0, -25.5), 0.95, 55.0, 0.65],
		["tree_1.glb", Vector3(10.2, 0.0, -25.5), 0.90, -135.0, 0.65],
	]
	for t: Array in trees:
		_place_env_prop(str(t[0]), t[1] as Vector3, float(t[2]), float(t[3]), float(t[4]))

	# Riverbank boulders, giant jungle ferns, tropical blossoms, logs, and misty mountain peaks
	var props: Array[Array] = [
		["rock_2.glb", Vector3(-5.8, -0.35, 4.8), 0.62, 15.0, 0.95],
		["rock_3.glb", Vector3(6.2, -0.35, 2.4), 0.58, -40.0, 0.95],
		["rock_5.glb", Vector3(-8.8, 0.0, 12.2), 0.72, 60.0, 0.95],
		["rock_6.glb", Vector3(8.8, 0.0, -10.5), 0.62, -75.0, 1.05],
		["rock_2.glb", Vector3(-8.8, 0.0, -22.0), 0.68, 25.0, 1.0],
		["rock_3.glb", Vector3(8.8, 0.0, -22.0), 0.65, -120.0, 1.0],
		["log_3.glb", Vector3(-6.2, 0.0, 14.5), 0.92, 30.0, 0.75],
		["log_2.glb", Vector3(6.8, 0.0, 11.5), 0.82, -52.0, 0.0],
		["bush_2.glb", Vector3(-7.4, 0.0, 7.4), 1.05, 10.0, 0.65],
		["bush_3.glb", Vector3(7.4, 0.0, 7.2), 1.05, -35.0, 0.65],
		["bush_1.glb", Vector3(-6.4, 0.0, -12.0), 0.95, 20.0, 0.65],
		["bush_2.glb", Vector3(6.4, 0.0, -12.0), 0.95, -40.0, 0.65],
		["plant_4.glb", Vector3(-4.2, 0.0, 11.2), 1.15, 25.0, 0.0],
		["plant_4.glb", Vector3(4.4, 0.0, 9.8), 1.15, -60.0, 0.0],
		["plant_2.glb", Vector3(-8.2, 0.0, -1.5), 1.25, 40.0, 0.0],
		["plant_5.glb", Vector3(8.2, 0.0, -2.5), 1.35, -20.0, 0.0],
		["plant_3.glb", Vector3(-6.5, 0.0, -16.8), 1.20, 70.0, 0.0],
		["plant_2.glb", Vector3(6.5, 0.0, -16.8), 1.20, -85.0, 0.0],
		["grass_1.glb", Vector3(-3.2, 0.0, 13.5), 2.0, 15.0, 0.0],
		["grass_1.glb", Vector3(3.4, 0.0, 7.5), 2.0, -45.0, 0.0],
		["grass_1.glb", Vector3(-3.5, 0.0, -9.2), 2.0, 65.0, 0.0],
		# Towering misty jungle peaks behind the Lost Temple exit gate
		["mounting_2.glb", Vector3(-22.0, -0.5, -48.0), 1.55, 20.0, 0.0],
		["mounting_3.glb", Vector3(0.0, -0.5, -50.0), 1.45, 0.0, 0.0],
		["mounting_1.glb", Vector3(23.0, -0.5, -47.0), 1.55, -25.0, 0.0],
	]
	for p: Array in props:
		_place_env_prop(str(p[0]), p[1] as Vector3, float(p[2]), float(p[3]), float(p[4]))
