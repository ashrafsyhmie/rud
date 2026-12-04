class_name MadLaboratorySlice
extends BackyardSlice

## World 4 — Mad Laboratory handcrafted level (`docs/WORLD_DESIGN.md`):
## Lab Entry Bay -> Steel Catwalk over Bubbling Ooze -> Readable Chemical Spills ->
## Experiment Floor (Toxic Slime, Walking Flask, Mutant Bubble, Experiment Bots) ->
## Scanner Arch Checkpoint -> Professor Goo Containment Ring -> Portal Exit Gate.

signal lab_hazard_touched(damage: int)

@export var flask_scene: PackedScene
@export var bubble_scene: PackedScene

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
	env.background_color = Color("#2C3E58")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#D2ECFF")
	env.ambient_light_energy = 0.56
	env.fog_enabled = true
	env.fog_light_color = Color("#3D5878")
	env.fog_density = 0.0050
	env_node.environment = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#EAF6FF")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-46.0, 28.0, 0.0)
	add_child(sun)


func _build_backyard_geometry() -> void:
	var mat_floor: StandardMaterial3D = _mat(Color("#4E6478"))
	var mat_wall: StandardMaterial3D = _mat(Color("#C4D5E2"))
	var mat_steel: StandardMaterial3D = _mat(Color("#697D8E"))
	var mat_walkway: StandardMaterial3D = _mat(Color("#36485A"))
	var mat_ooze: StandardMaterial3D = StandardMaterial3D.new()
	mat_ooze.albedo_color = Color("#7CE038")
	mat_ooze.roughness = 0.22
	mat_ooze.emission_enabled = true
	mat_ooze.emission = Color("#58C424") * 0.50

	var mat_cyan: StandardMaterial3D = StandardMaterial3D.new()
	mat_cyan.albedo_color = Color("#5DD4D6")
	mat_cyan.emission_enabled = true
	mat_cyan.emission = Color("#5DD4D6") * 0.78

	var mat_purple: StandardMaterial3D = StandardMaterial3D.new()
	mat_purple.albedo_color = Color("#A07BEF")
	mat_purple.emission_enabled = true
	mat_purple.emission = Color("#A07BEF") * 0.65

	# South Lab Bay (Z = +23.5..+6.2) & North Experiment Wing (Z = +1.4..-36.5)
	_add_slab(Vector3(0.0, -0.5, 14.85), Vector3(30.0, 1.0, 17.3), mat_floor)
	_add_slab(Vector3(0.0, -0.5, -17.55), Vector3(30.0, 1.0, 37.9), mat_floor)

	# Glowing Lime Ooze Vat Channel between Z = +1.4 and Z = +6.2
	_add_slab(Vector3(0.0, -1.15, 3.8), Vector3(30.0, 0.5, 5.2), mat_walkway)
	var vat_mesh: MeshInstance3D = MeshInstance3D.new()
	var vm: BoxMesh = BoxMesh.new()
	vm.size = Vector3(29.4, 0.30, 4.8)
	vat_mesh.mesh = vm
	vat_mesh.material_override = mat_ooze
	vat_mesh.position = Vector3(0.0, -0.45, 3.8)
	add_child(vat_mesh)

	_add_invisible_blocker(Vector3(-9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))
	_add_invisible_blocker(Vector3(9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))

	# Wide Steel Catwalk Bridge with Neon-Cyan Side Rails
	_add_wall(Vector3(0.0, -0.05, 3.8), Vector3(6.0, 0.30, 6.0), mat_steel)
	for side: float in [-1.0, 1.0]:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var rb: BoxMesh = BoxMesh.new()
		rb.size = Vector3(0.18, 0.16, 5.8)
		rail.mesh = rb
		rail.material_override = mat_cyan
		rail.position = Vector3(side * 2.85, 0.18, 3.8)
		add_child(rail)

	# Perimeter Lab Bulkhead Walls
	_add_wall(Vector3(-14.6, 1.8, -7.5), Vector3(1.0, 3.6, 62.0), mat_wall)
	_add_wall(Vector3(14.6, 1.8, -7.5), Vector3(1.0, 3.6, 62.0), mat_wall)
	_add_wall(Vector3(0.0, 1.8, 23.2), Vector3(30.0, 3.6, 1.0), mat_wall)
	_add_wall(Vector3(0.0, 1.8, -36.5), Vector3(30.0, 3.6, 1.0), mat_wall)

	# Central Steel Walkway Strip + Glowing Cyan Energy Stripes
	for z_seg: Array in [[11.4, 7.6], [-5.2, 11.4]]:
		var strip: MeshInstance3D = MeshInstance3D.new()
		var sbox: BoxMesh = BoxMesh.new()
		sbox.size = Vector3(3.0, 0.04, float(z_seg[1]))
		strip.mesh = sbox
		strip.material_override = mat_walkway
		strip.position = Vector3(0.0, 0.02, float(z_seg[0]))
		add_child(strip)

	# Giant Bubbling Specimen Tanks & Lab Workbenches flanking the room
	var tank_positions: Array[Array] = [
		[Vector3(-9.8, 0.0, 14.5), mat_cyan],
		[Vector3(9.8, 0.0, 14.5), mat_purple],
		[Vector3(-9.8, 0.0, -1.0), mat_ooze],
		[Vector3(9.8, 0.0, -1.0), mat_cyan],
		[Vector3(-9.8, 0.0, -18.0), mat_purple],
		[Vector3(9.8, 0.0, -18.0), mat_ooze],
		[Vector3(-9.8, 0.0, -27.5), mat_cyan],
		[Vector3(9.8, 0.0, -27.5), mat_purple],
	]
	for tp: Array in tank_positions:
		_build_specimen_tank(tp[0] as Vector3, tp[1] as Material, mat_steel)

	# Readable Lab Hazards: 2 Glowing Acid Spill Pools
	_build_chemical_spill(Vector3(-5.0, 0.02, -2.2), 1.95)
	_build_chemical_spill(Vector3(5.0, 0.02, -7.2), 1.95)

	# Neon Scanner Archway Checkpoint at Z = -12.5
	_add_wall(Vector3(-3.8, 2.0, -12.5), Vector3(0.95, 4.0, 0.95), mat_steel)
	_add_wall(Vector3(3.8, 2.0, -12.5), Vector3(0.95, 4.0, 0.95), mat_steel)
	_add_wall(Vector3(0.0, 4.25, -12.5), Vector3(8.8, 0.72, 1.1), mat_steel)

	var scan_bar: MeshInstance3D = MeshInstance3D.new()
	var sb_box: BoxMesh = BoxMesh.new()
	sb_box.size = Vector3(4.2, 0.28, 1.2)
	scan_bar.mesh = sb_box
	scan_bar.material_override = mat_cyan
	scan_bar.position = Vector3(0.0, 4.25, -12.5)
	add_child(scan_bar)

	var cp_area: Area3D = Area3D.new()
	cp_area.collision_layer = 16
	cp_area.collision_mask = 2
	cp_area.position = Vector3(0.0, 1.2, -12.5)
	var cp_col: CollisionShape3D = CollisionShape3D.new()
	var cp_box: BoxShape3D = BoxShape3D.new()
	cp_box.size = Vector3(7.0, 2.6, 1.6)
	cp_col.shape = cp_box
	cp_area.add_child(cp_col)
	cp_area.body_entered.connect(_on_lab_checkpoint_entered)
	add_child(cp_area)

	# Cryo-Portal Exit Gate behind Professor Goo Arena at Z = -33.2
	_add_wall(Vector3(-2.5, 2.0, -33.2), Vector3(0.85, 4.0, 0.85), mat_steel)
	_add_wall(Vector3(2.5, 2.0, -33.2), Vector3(0.85, 4.0, 0.85), mat_steel)

	_exit_mat_locked = _mat(Color("#3D4C5C"))
	_exit_mat_open = StandardMaterial3D.new()
	_exit_mat_open.albedo_color = Color("#5DD4D6")
	_exit_mat_open.emission_enabled = true
	_exit_mat_open.emission = Color("#5DD4D6") * 0.80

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

	# 1. Toxic Slime bouncing near entry bay
	var slime: AngryCarrot = (carrot_scene.instantiate() as AngryCarrot) if carrot_scene != null else ToxicSlime.new()
	slime.position = Vector3(-1.9, 0.15, 9.4)
	slime.target_player = player
	add_child(slime)

	# 2. Mutant Bubbles hovering near catwalk & inner lab
	for b_pos: Vector3 in [Vector3(2.3, 0.15, 8.8), Vector3(-2.4, 0.15, -5.6)]:
		var bub: AngryCarrot = (bubble_scene.instantiate() as AngryCarrot) if bubble_scene != null else MutantBubble.new()
		bub.position = b_pos
		bub.target_player = player
		add_child(bub)

	# 3. Walking Flask waddling beside the central lab walkway
	var flask: AngryCarrot = (flask_scene.instantiate() as AngryCarrot) if flask_scene != null else WalkingFlask.new()
	flask.position = Vector3(2.2, 0.15, -1.6)
	flask.target_player = player
	add_child(flask)

	# 4. Two Heavy Experiment Bots guarding the Scanner Arch Checkpoint
	for bot_pos: Vector3 in [Vector3(-2.2, 0.15, -9.8), Vector3(2.2, 0.15, -9.8)]:
		var bot: AngryCarrot = (avocado_scene.instantiate() as AngryCarrot) if avocado_scene != null else ExperimentBot.new()
		bot.position = bot_pos
		bot.target_player = player
		add_child(bot)

	if boss_arena_scene != null:
		boss_controller = boss_arena_scene.instantiate() as BossEncounterController
	if boss_controller == null:
		boss_controller = BossEncounterController.new()
		if ResourceLoader.exists("res://resources/worlds/mad_laboratory.tres"):
			boss_controller.world_config = load("res://resources/worlds/mad_laboratory.tres") as WorldConfigData
	boss_controller.position = Vector3(0.0, 0.0, -23.0)
	add_child(boss_controller)


func _on_lab_checkpoint_entered(body: Node3D) -> void:
	if body is PlayerRud and not _checkpoint_activated:
		_checkpoint_activated = true
		_checkpoint_pos = Vector3(0.0, 0.25, -12.5)
		checkpoint_reached.emit("Lab Scanner Checkpoint Saved! Enter the glowing ring to challenge Professor Goo (Virtual Science)!")


func _build_specimen_tank(pos: Vector3, liquid_mat: Material, steel_mat: Material) -> void:
	_add_wall(pos + Vector3(0.0, 0.4, 0.0), Vector3(2.1, 0.8, 2.1), steel_mat)
	var tube: MeshInstance3D = MeshInstance3D.new()
	var tc: CylinderMesh = CylinderMesh.new()
	tc.top_radius = 0.82
	tc.bottom_radius = 0.82
	tc.height = 3.2
	tc.radial_segments = 14
	tube.mesh = tc
	tube.material_override = liquid_mat
	tube.position = pos + Vector3(0.0, 2.4, 0.0)
	add_child(tube)

	var cap: MeshInstance3D = MeshInstance3D.new()
	var cb: CylinderMesh = CylinderMesh.new()
	cb.top_radius = 1.05
	cb.bottom_radius = 1.05
	cb.height = 0.45
	cap.mesh = cb
	cap.material_override = steel_mat
	cap.position = pos + Vector3(0.0, 4.15, 0.0)
	add_child(cap)


func _build_chemical_spill(center: Vector3, radius: float) -> void:
	var outer: MeshInstance3D = MeshInstance3D.new()
	var rc: CylinderMesh = CylinderMesh.new()
	rc.top_radius = radius
	rc.bottom_radius = radius + 0.12
	rc.height = 0.08
	outer.mesh = rc
	var warn_mat: StandardMaterial3D = StandardMaterial3D.new()
	warn_mat.albedo_color = Color("#F7C25A")
	warn_mat.emission_enabled = true
	warn_mat.emission = Color("#EF8D3A") * 0.45
	outer.material_override = warn_mat
	outer.position = center
	add_child(outer)

	var pool: MeshInstance3D = MeshInstance3D.new()
	var pc: CylinderMesh = CylinderMesh.new()
	pc.top_radius = radius - 0.22
	pc.bottom_radius = radius - 0.22
	pc.height = 0.11
	pool.mesh = pc
	var acid_mat: StandardMaterial3D = StandardMaterial3D.new()
	acid_mat.albedo_color = Color("#7CE038")
	acid_mat.emission_enabled = true
	acid_mat.emission = Color("#7CE038") * 0.65
	pool.material_override = acid_mat
	pool.position = center + Vector3(0.0, 0.02, 0.0)
	add_child(pool)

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
			lab_hazard_touched.emit(10)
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
