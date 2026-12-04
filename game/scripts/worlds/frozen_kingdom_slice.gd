class_name FrozenKingdomSlice
extends BackyardSlice

## World 5 — Frozen Kingdom handcrafted level (`docs/WORLD_DESIGN.md`):
## Snowbound Pine Courtyard -> Crystalline Ice Bridge over Glacial Chasm ->
## Readable Frost-Spike Geyser Hazards -> Glacier Plaza (Snow Slime, Frost Bats,
## Angry Snowman, Ice Knights) -> Aurora Ice Arch Checkpoint -> Frost King Sudoku Arena -> Bifrost Exit Gate.

signal frozen_hazard_touched(damage: int)

@export var snowman_scene: PackedScene
@export var bat_scene: PackedScene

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
	env.background_color = Color("#5CA8DC")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#D6EEFF")
	env.ambient_light_energy = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color("#9FD6F5")
	env.fog_density = 0.0042
	env_node.environment = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF4DB")
	sun.light_energy = 0.68
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-44.0, 32.0, 0.0)
	add_child(sun)


func _build_backyard_geometry() -> void:
	var mat_snow: StandardMaterial3D = _mat(Color("#D8ECFC"))
	var mat_glacier_wall: StandardMaterial3D = _mat(Color("#9BD3F5"))
	var mat_ice_path: StandardMaterial3D = StandardMaterial3D.new()
	mat_ice_path.albedo_color = Color("#9BE4FF")
	mat_ice_path.roughness = 0.20
	mat_ice_path.metallic = 0.15

	var mat_chasm: StandardMaterial3D = StandardMaterial3D.new()
	mat_chasm.albedo_color = Color("#24528A")
	mat_chasm.roughness = 0.25
	mat_chasm.emission_enabled = true
	mat_chasm.emission = Color("#3D85C6") * 0.35

	var mat_aurora: StandardMaterial3D = StandardMaterial3D.new()
	mat_aurora.albedo_color = Color("#5CF2D6")
	mat_aurora.emission_enabled = true
	mat_aurora.emission = Color("#5DD4D6") * 0.78

	var mat_crystal: StandardMaterial3D = StandardMaterial3D.new()
	mat_crystal.albedo_color = Color("#A8ECFF")
	mat_crystal.roughness = 0.18
	mat_crystal.emission_enabled = true
	mat_crystal.emission = Color("#5BA8FF") * 0.55

	# South Snowbound Courtyard (Z = +23.5..+6.2) & North Glacier Plaza (Z = +1.4..-36.5)
	_add_slab(Vector3(0.0, -0.5, 14.85), Vector3(30.0, 1.0, 17.3), mat_snow)
	_add_slab(Vector3(0.0, -0.5, -17.55), Vector3(30.0, 1.0, 37.9), mat_snow)

	# Deep Sapphire Glacial Chasm between Z = +1.4 and Z = +6.2
	_add_slab(Vector3(0.0, -1.25, 3.8), Vector3(30.0, 0.5, 5.2), mat_chasm)
	_add_invisible_blocker(Vector3(-9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))
	_add_invisible_blocker(Vector3(9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))

	# Gleaming Crystalline Ice Bridge with Aurora Crystal Posts
	_add_wall(Vector3(0.0, -0.04, 3.8), Vector3(6.2, 0.30, 6.0), mat_ice_path)
	for side: float in [-1.0, 1.0]:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var rb: BoxMesh = BoxMesh.new()
		rb.size = Vector3(0.22, 0.24, 5.8)
		rail.mesh = rb
		rail.material_override = mat_aurora
		rail.position = Vector3(side * 2.90, 0.20, 3.8)
		add_child(rail)

		for pz: float in [1.4, 6.2]:
			var post: MeshInstance3D = MeshInstance3D.new()
			var pp: PrismMesh = PrismMesh.new()
			pp.size = Vector3(0.55, 1.25, 0.55)
			post.mesh = pp
			post.material_override = mat_crystal
			post.position = Vector3(side * 2.90, 0.65, pz)
			add_child(post)

	# Sculpted Glacial Cliff Walls enclosing the arena valley
	_add_wall(Vector3(-14.6, 1.8, -7.5), Vector3(1.2, 3.6, 62.0), mat_glacier_wall)
	_add_wall(Vector3(14.6, 1.8, -7.5), Vector3(1.2, 3.6, 62.0), mat_glacier_wall)
	_add_wall(Vector3(0.0, 1.8, 23.2), Vector3(30.0, 3.6, 1.2), mat_glacier_wall)
	_add_wall(Vector3(0.0, 1.8, -36.5), Vector3(30.0, 3.6, 1.2), mat_glacier_wall)

	# Central Frosted Ice Road Strip leading north
	for z_seg: Array in [[11.4, 7.6], [-5.2, 11.4]]:
		var strip: MeshInstance3D = MeshInstance3D.new()
		var sbox: BoxMesh = BoxMesh.new()
		sbox.size = Vector3(3.2, 0.04, float(z_seg[1]))
		strip.mesh = sbox
		strip.material_override = mat_ice_path
		strip.position = Vector3(0.0, 0.02, float(z_seg[0]))
		add_child(strip)

	# Snow-Laden Pine Trees & Towering Glowing Ice Crystal Clusters flanking the route
	for p_pos: Vector3 in [
		Vector3(-9.5, 0.0, 16.5), Vector3(9.5, 0.0, 16.5),
		Vector3(-10.5, 0.0, 9.5), Vector3(10.5, 0.0, 9.5),
		Vector3(-10.2, 0.0, -3.5), Vector3(10.2, 0.0, -3.5),
		Vector3(-10.5, 0.0, -16.5), Vector3(10.5, 0.0, -16.5),
		Vector3(-10.2, 0.0, -29.0), Vector3(10.2, 0.0, -29.0),
	]:
		_build_snowy_pine(p_pos, mat_snow)

	for c_pos: Vector3 in [
		Vector3(-7.6, 0.0, 12.8), Vector3(7.6, 0.0, 12.8),
		Vector3(-8.4, 0.0, -8.8), Vector3(8.4, 0.0, -8.8),
		Vector3(-8.8, 0.0, -22.5), Vector3(8.8, 0.0, -22.5),
	]:
		_build_crystal_cluster(c_pos, mat_crystal, mat_aurora)

	# Distant Snow-Capped Mountain Backdrop
	for m_spec: Array in [
		["mounting_1.glb", Vector3(-16.0, -0.5, -45.0), 1.65, 12.0],
		["mounting_2.glb", Vector3(2.0, -0.5, -48.0), 1.85, -18.0],
		["mounting_3.glb", Vector3(18.0, -0.5, -44.0), 1.55, -35.0],
	]:
		_place_snow_mountain(str(m_spec[0]), m_spec[1] as Vector3, float(m_spec[2]), float(m_spec[3]), mat_snow)

	# Readable Hazards: 2 Freezing Frost-Spike Geyser Rings on the North Glacier Plaza
	_build_frost_spike_hazard(Vector3(-5.0, 0.02, -2.2), 1.95, mat_crystal)
	_build_frost_spike_hazard(Vector3(5.0, 0.02, -7.2), 1.95, mat_crystal)

	# Aurora Ice Archway Checkpoint at Z = -12.5
	_add_wall(Vector3(-3.8, 2.1, -12.5), Vector3(1.0, 4.2, 1.0), mat_glacier_wall)
	_add_wall(Vector3(3.8, 2.1, -12.5), Vector3(1.0, 4.2, 1.0), mat_glacier_wall)
	_add_wall(Vector3(0.0, 4.35, -12.5), Vector3(8.8, 0.72, 1.1), mat_glacier_wall)

	var arch_gem: MeshInstance3D = MeshInstance3D.new()
	var ag_box: BoxMesh = BoxMesh.new()
	ag_box.size = Vector3(4.4, 0.30, 1.22)
	arch_gem.mesh = ag_box
	arch_gem.material_override = mat_aurora
	arch_gem.position = Vector3(0.0, 4.35, -12.5)
	add_child(arch_gem)

	var cp_area: Area3D = Area3D.new()
	cp_area.collision_layer = 16
	cp_area.collision_mask = 2
	cp_area.position = Vector3(0.0, 1.2, -12.5)
	var cp_col: CollisionShape3D = CollisionShape3D.new()
	var cp_box: BoxShape3D = BoxShape3D.new()
	cp_box.size = Vector3(7.0, 2.6, 1.6)
	cp_col.shape = cp_box
	cp_area.add_child(cp_col)
	cp_area.body_entered.connect(_on_frozen_checkpoint_entered)
	add_child(cp_area)

	# Aurora Bifrost Exit Gate behind Frost King Arena at Z = -33.2
	_add_wall(Vector3(-2.5, 2.0, -33.2), Vector3(0.88, 4.0, 0.88), mat_glacier_wall)
	_add_wall(Vector3(2.5, 2.0, -33.2), Vector3(0.88, 4.0, 0.88), mat_glacier_wall)

	_exit_mat_locked = _mat(Color("#547899"))
	_exit_mat_open = mat_aurora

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

	# 1. Snow Slime bouncing in the Snowy Pine Courtyard
	var slime: AngryCarrot = (carrot_scene.instantiate() as AngryCarrot) if carrot_scene != null else SnowSlime.new()
	slime.position = Vector3(-1.9, 0.15, 9.4)
	slime.target_player = player
	add_child(slime)

	# 2. Frost Bats swooping near the Ice Bridge & North Glacier
	for b_pos: Vector3 in [Vector3(2.3, 0.15, 8.8), Vector3(-2.4, 0.15, -5.6)]:
		var bat: AngryCarrot = (bat_scene.instantiate() as AngryCarrot) if bat_scene != null else FrostBat.new()
		bat.position = b_pos
		bat.target_player = player
		add_child(bat)

	# 3. Angry Snowman waddling beside the central frosted road
	var snowman: AngryCarrot = (snowman_scene.instantiate() as AngryCarrot) if snowman_scene != null else AngrySnowman.new()
	snowman.position = Vector3(2.2, 0.15, -1.6)
	snowman.target_player = player
	add_child(snowman)

	# 4. Twin Armored Ice Knights guarding the Aurora Arch Checkpoint
	for k_pos: Vector3 in [Vector3(-2.2, 0.15, -9.8), Vector3(2.2, 0.15, -9.8)]:
		var knight: AngryCarrot = (avocado_scene.instantiate() as AngryCarrot) if avocado_scene != null else IceKnight.new()
		knight.position = k_pos
		knight.target_player = player
		add_child(knight)

	if boss_arena_scene != null:
		boss_controller = boss_arena_scene.instantiate() as BossEncounterController
	if boss_controller == null:
		boss_controller = BossEncounterController.new()
		if ResourceLoader.exists("res://resources/worlds/frozen_kingdom.tres"):
			boss_controller.world_config = load("res://resources/worlds/frozen_kingdom.tres") as WorldConfigData
	boss_controller.position = Vector3(0.0, 0.0, -23.0)
	add_child(boss_controller)


func _on_frozen_checkpoint_entered(body: Node3D) -> void:
	if body is PlayerRud and not _checkpoint_activated:
		_checkpoint_activated = true
		_checkpoint_pos = Vector3(0.0, 0.25, -12.5)
		checkpoint_reached.emit("Aurora Arch Checkpoint Saved! Step into Frost King's Ice Ring to solve 4x4 Mini-Sudoku!")


func _build_snowy_pine(pos: Vector3, snow_mat: Material) -> void:
	var mat_trunk: StandardMaterial3D = _mat(Color("#5C3D28"))
	var mat_pine: StandardMaterial3D = _mat(Color("#2D6B52"))

	var trunk: MeshInstance3D = MeshInstance3D.new()
	var tc: CylinderMesh = CylinderMesh.new()
	tc.top_radius = 0.26
	tc.bottom_radius = 0.34
	tc.height = 1.4
	trunk.mesh = tc
	trunk.material_override = mat_trunk
	trunk.position = pos + Vector3(0.0, 0.7, 0.0)
	add_child(trunk)

	for tier: Array in [[1.55, 1.5, 1.6], [1.18, 1.35, 2.55], [0.78, 1.15, 3.35]]:
		var cone: MeshInstance3D = MeshInstance3D.new()
		var cc: CylinderMesh = CylinderMesh.new()
		cc.top_radius = 0.06
		cc.bottom_radius = float(tier[0])
		cc.height = float(tier[1])
		cc.radial_segments = 8
		cone.mesh = cc
		cone.material_override = mat_pine
		cone.position = pos + Vector3(0.0, float(tier[2]), 0.0)
		add_child(cone)

		var cap: MeshInstance3D = MeshInstance3D.new()
		var sc: CylinderMesh = CylinderMesh.new()
		sc.top_radius = 0.05
		sc.bottom_radius = float(tier[0]) * 0.68
		sc.height = float(tier[1]) * 0.48
		sc.radial_segments = 8
		cap.mesh = sc
		cap.material_override = snow_mat
		cap.position = pos + Vector3(0.0, float(tier[2]) + float(tier[1]) * 0.26, 0.0)
		add_child(cap)


func _build_crystal_cluster(pos: Vector3, crystal_mat: Material, aurora_mat: Material) -> void:
	for shard: Array in [
		[Vector3(0.0, 1.15, 0.0), Vector3(0.75, 2.3, 0.75), Vector3.ZERO, crystal_mat],
		[Vector3(-0.48, 0.72, 0.22), Vector3(0.52, 1.45, 0.52), Vector3(8.0, 15.0, 18.0), aurora_mat],
		[Vector3(0.46, 0.68, -0.18), Vector3(0.48, 1.35, 0.48), Vector3(-10.0, -20.0, -16.0), crystal_mat],
	]:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var pr: PrismMesh = PrismMesh.new()
		pr.size = shard[1] as Vector3
		mi.mesh = pr
		mi.material_override = shard[3] as Material
		mi.position = pos + (shard[0] as Vector3)
		mi.rotation_degrees = shard[2] as Vector3
		add_child(mi)


func _place_snow_mountain(file_name: String, pos: Vector3, uniform_scale: float, yaw_deg: float, snow_mat: Material) -> void:
	var path: String = "res://assets/models/environment/" + file_name
	if not ResourceLoader.exists(path):
		return
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return
	var inst: Node3D = packed.instantiate() as Node3D
	inst.position = pos
	inst.scale = Vector3.ONE * uniform_scale
	inst.rotation_degrees.y = yaw_deg
	for node: Node in inst.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = snow_mat
	add_child(inst)


func _build_frost_spike_hazard(center: Vector3, radius: float, crystal_mat: Material) -> void:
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
	var frost_mat: StandardMaterial3D = StandardMaterial3D.new()
	frost_mat.albedo_color = Color("#46C2FF")
	frost_mat.emission_enabled = true
	frost_mat.emission = Color("#5DD4D6") * 0.65
	pool.material_override = frost_mat
	pool.position = center + Vector3(0.0, 0.02, 0.0)
	add_child(pool)

	# Readable jagged ice spikes jutting up inside the hazard ring
	for off: Vector3 in [Vector3(0.0, 0.36, 0.0), Vector3(-0.62, 0.26, 0.42), Vector3(0.62, 0.26, -0.42)]:
		var sp: MeshInstance3D = MeshInstance3D.new()
		var pr: PrismMesh = PrismMesh.new()
		pr.size = Vector3(0.38, 0.68, 0.38)
		sp.mesh = pr
		sp.material_override = crystal_mat
		sp.position = center + off
		add_child(sp)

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
			frozen_hazard_touched.emit(10)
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
