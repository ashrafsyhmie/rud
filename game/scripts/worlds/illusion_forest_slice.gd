class_name IllusionForestSlice
extends BackyardSlice

## World 6 Finale — Illusion Forest handcrafted level (`docs/WORLD_DESIGN.md`):
## Twilight Bioluminescent Grove -> Shimmering Mirror-Glass Bridge over Mirage Chasm ->
## Readable Mirage Spore-Ring Hazards -> Mirror Glade (Mimic Mushroom, Mirror Ghosts,
## Invisible Slime, Copycat Sprouts) -> Twin Mirror-Gate Checkpoint ->
## The Copycat Find-the-Difference Arena -> Golden Core of Wisdom Sanctuary Gate.

signal illusion_hazard_touched(damage: int)

@export var slime_scene: PackedScene
@export var ghost_scene: PackedScene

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
	env.background_color = Color("#312456")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#DCE4FF")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("#523C80")
	env.fog_density = 0.0045
	env_node.environment = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFECC8")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
	add_child(sun)


func _build_backyard_geometry() -> void:
	var mat_turf: StandardMaterial3D = _mat(Color("#324E63"))
	var mat_hedge: StandardMaterial3D = _mat(Color("#46326E"))
	var mat_path: StandardMaterial3D = _mat(Color("#65528F"))

	var mat_mirror: StandardMaterial3D = StandardMaterial3D.new()
	mat_mirror.albedo_color = Color("#9CF4FF")
	mat_mirror.roughness = 0.14
	mat_mirror.metallic = 0.35
	mat_mirror.emission_enabled = true
	mat_mirror.emission = Color("#5DD4D6") * 0.45

	var mat_gold: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold.albedo_color = Color("#F7C25A")
	mat_gold.roughness = 0.32
	mat_gold.emission_enabled = true
	mat_gold.emission = Color("#EF8D3A") * 0.38

	var mat_chasm: StandardMaterial3D = StandardMaterial3D.new()
	mat_chasm.albedo_color = Color("#6A2CA8")
	mat_chasm.emission_enabled = true
	mat_chasm.emission = Color("#A07BEF") * 0.42

	var mat_teal_glow: StandardMaterial3D = StandardMaterial3D.new()
	mat_teal_glow.albedo_color = Color("#5CF2D6")
	mat_teal_glow.emission_enabled = true
	mat_teal_glow.emission = Color("#5CF2D6") * 0.78

	# South Twilight Grove (Z = +23.5..+6.2) & North Mirror Glade (Z = +1.4..-36.5)
	_add_slab(Vector3(0.0, -0.5, 14.85), Vector3(30.0, 1.0, 17.3), mat_turf)
	_add_slab(Vector3(0.0, -0.5, -17.55), Vector3(30.0, 1.0, 37.9), mat_turf)

	# Glowing Violet Mirage Chasm between Z = +1.4 and Z = +6.2
	_add_slab(Vector3(0.0, -1.20, 3.8), Vector3(30.0, 0.5, 5.2), mat_chasm)
	_add_invisible_blocker(Vector3(-9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))
	_add_invisible_blocker(Vector3(9.2, 0.8, 3.8), Vector3(12.2, 2.2, 4.6))

	# Shimmering Mirror-Glass Bridge with Golden Frame Rails
	_add_wall(Vector3(0.0, -0.04, 3.8), Vector3(6.2, 0.30, 6.0), mat_mirror)
	for side: float in [-1.0, 1.0]:
		var rail: MeshInstance3D = MeshInstance3D.new()
		var rb: BoxMesh = BoxMesh.new()
		rb.size = Vector3(0.22, 0.24, 5.8)
		rail.mesh = rb
		rail.material_override = mat_gold
		rail.position = Vector3(side * 2.90, 0.20, 3.8)
		add_child(rail)

	# Enchanted Twilight Hedge/Cliff Walls enclosing the forest glade
	_add_wall(Vector3(-14.6, 1.8, -7.5), Vector3(1.2, 3.6, 62.0), mat_hedge)
	_add_wall(Vector3(14.6, 1.8, -7.5), Vector3(1.2, 3.6, 62.0), mat_hedge)
	_add_wall(Vector3(0.0, 1.8, 23.2), Vector3(30.0, 3.6, 1.2), mat_hedge)
	_add_wall(Vector3(0.0, 1.8, -36.5), Vector3(30.0, 3.6, 1.2), mat_hedge)

	# Central Lavender Stone Trail
	for z_seg: Array in [[11.4, 7.6], [-5.2, 11.4]]:
		var strip: MeshInstance3D = MeshInstance3D.new()
		var sbox: BoxMesh = BoxMesh.new()
		sbox.size = Vector3(3.2, 0.04, float(z_seg[1]))
		strip.mesh = sbox
		strip.material_override = mat_path
		strip.position = Vector3(0.0, 0.02, float(z_seg[0]))
		add_child(strip)

	# Giant Bioluminescent Forest Mushrooms & Standing Illusion Mirrors flanking the glade
	for m_pos: Vector3 in [
		Vector3(-9.5, 0.0, 16.0), Vector3(9.5, 0.0, 16.0),
		Vector3(-10.2, 0.0, 8.8), Vector3(10.2, 0.0, 8.8),
		Vector3(-10.2, 0.0, -4.0), Vector3(10.2, 0.0, -4.0),
		Vector3(-10.4, 0.0, -17.0), Vector3(10.4, 0.0, -17.0),
		Vector3(-10.0, 0.0, -28.5), Vector3(10.0, 0.0, -28.5),
	]:
		_build_giant_glow_mushroom(m_pos, mat_teal_glow)

	for mir_spec: Array in [
		[Vector3(-7.6, 0.0, 12.2), 24.0],
		[Vector3(7.6, 0.0, 12.2), -24.0],
		[Vector3(-8.4, 0.0, -9.0), 18.0],
		[Vector3(8.4, 0.0, -9.0), -18.0],
		[Vector3(-8.8, 0.0, -23.0), 28.0],
		[Vector3(8.8, 0.0, -23.0), -28.0],
	]:
		_build_standing_mirror_prop(mir_spec[0] as Vector3, float(mir_spec[1]), mat_gold, mat_mirror)

	# Readable Hazards: 2 Swirling Mirage Spore-Ring Hazards
	_build_mirage_hazard(Vector3(-5.0, 0.02, -2.2), 1.95, mat_teal_glow)
	_build_mirage_hazard(Vector3(5.0, 0.02, -7.2), 1.95, mat_teal_glow)

	# Twin Mirror-Gate Archway Checkpoint at Z = -12.5
	_add_wall(Vector3(-3.8, 2.1, -12.5), Vector3(1.0, 4.2, 1.0), mat_hedge)
	_add_wall(Vector3(3.8, 2.1, -12.5), Vector3(1.0, 4.2, 1.0), mat_hedge)
	_add_wall(Vector3(0.0, 4.35, -12.5), Vector3(8.8, 0.72, 1.1), mat_gold)

	var arch_gem: MeshInstance3D = MeshInstance3D.new()
	var ag_box: BoxMesh = BoxMesh.new()
	ag_box.size = Vector3(4.4, 0.30, 1.24)
	arch_gem.mesh = ag_box
	arch_gem.material_override = mat_mirror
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
	cp_area.body_entered.connect(_on_illusion_checkpoint_entered)
	add_child(cp_area)

	# Golden Core of Wisdom Finale Sanctuary Gate behind The Copycat Arena at Z = -33.2
	_add_wall(Vector3(-2.5, 2.0, -33.2), Vector3(0.88, 4.0, 0.88), mat_gold)
	_add_wall(Vector3(2.5, 2.0, -33.2), Vector3(0.88, 4.0, 0.88), mat_gold)

	_exit_mat_locked = _mat(Color("#4E3C73"))
	_exit_mat_open = mat_gold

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

	# 1. Mimic Mushroom hopping in the Twilight Grove
	var mush: AngryCarrot = (carrot_scene.instantiate() as AngryCarrot) if carrot_scene != null else MimicMushroom.new()
	mush.position = Vector3(-1.9, 0.15, 9.4)
	mush.target_player = player
	add_child(mush)

	# 2. Mirror Ghosts hovering near the Mirror Bridge & North Glade
	for g_pos: Vector3 in [Vector3(2.3, 0.15, 8.8), Vector3(-2.4, 0.15, -5.6)]:
		var ghost: AngryCarrot = (ghost_scene.instantiate() as AngryCarrot) if ghost_scene != null else MirrorGhost.new()
		ghost.position = g_pos
		ghost.target_player = player
		add_child(ghost)

	# 3. Invisible Slime shimmering beside the lavender trail
	var slime: AngryCarrot = (slime_scene.instantiate() as AngryCarrot) if slime_scene != null else InvisibleSlime.new()
	slime.position = Vector3(2.2, 0.15, -1.6)
	slime.target_player = player
	add_child(slime)

	# 4. Twin Armored Copycat Sprouts wearing fake RUD masks guarding the Mirror Arch Checkpoint
	for c_pos: Vector3 in [Vector3(-2.2, 0.15, -9.8), Vector3(2.2, 0.15, -9.8)]:
		var sprout: AngryCarrot = (avocado_scene.instantiate() as AngryCarrot) if avocado_scene != null else CopycatSprout.new()
		sprout.position = c_pos
		sprout.target_player = player
		add_child(sprout)

	if boss_arena_scene != null:
		boss_controller = boss_arena_scene.instantiate() as BossEncounterController
	if boss_controller == null:
		boss_controller = BossEncounterController.new()
		if ResourceLoader.exists("res://resources/worlds/illusion_forest.tres"):
			boss_controller.world_config = load("res://resources/worlds/illusion_forest.tres") as WorldConfigData
	boss_controller.position = Vector3(0.0, 0.0, -23.0)
	add_child(boss_controller)


func _on_illusion_checkpoint_entered(body: Node3D) -> void:
	if body is PlayerRud and not _checkpoint_activated:
		_checkpoint_activated = true
		_checkpoint_pos = Vector3(0.0, 0.25, -12.5)
		checkpoint_reached.emit("Mirror Arch Checkpoint Saved! Enter the Grand Mirror Ring to outsmart The Copycat (Find-the-Difference)!")


func _build_giant_glow_mushroom(pos: Vector3, spot_mat: Material) -> void:
	var mat_stalk: StandardMaterial3D = _mat(Color("#EDE2D0"))
	var mat_cap: StandardMaterial3D = StandardMaterial3D.new()
	mat_cap.albedo_color = Color("#7E3FD6")
	mat_cap.emission_enabled = true
	mat_cap.emission = Color("#6B2FC2") * 0.35

	var stalk: MeshInstance3D = MeshInstance3D.new()
	var sc: CylinderMesh = CylinderMesh.new()
	sc.top_radius = 0.35
	sc.bottom_radius = 0.48
	sc.height = 2.4
	stalk.mesh = sc
	stalk.material_override = mat_stalk
	stalk.position = pos + Vector3(0.0, 1.2, 0.0)
	add_child(stalk)

	var cap: MeshInstance3D = MeshInstance3D.new()
	var cs: SphereMesh = SphereMesh.new()
	cs.radius = 1.65
	cs.height = 1.35
	cap.mesh = cs
	cap.material_override = mat_cap
	cap.position = pos + Vector3(0.0, 2.55, 0.0)
	add_child(cap)

	for off: Vector3 in [Vector3(0.0, 3.22, 0.0), Vector3(-0.75, 2.95, 0.45), Vector3(0.75, 2.95, -0.45)]:
		var spot: MeshInstance3D = MeshInstance3D.new()
		var sp: SphereMesh = SphereMesh.new()
		sp.radius = 0.22
		sp.height = 0.26
		spot.mesh = sp
		spot.material_override = spot_mat
		spot.position = pos + off
		add_child(spot)


func _build_standing_mirror_prop(pos: Vector3, yaw_deg: float, gold_mat: Material, glass_mat: Material) -> void:
	var root_n: Node3D = Node3D.new()
	root_n.position = pos
	root_n.rotation_degrees.y = yaw_deg
	add_child(root_n)

	var frame: MeshInstance3D = MeshInstance3D.new()
	var fb: BoxMesh = BoxMesh.new()
	fb.size = Vector3(1.65, 2.55, 0.22)
	frame.mesh = fb
	frame.material_override = gold_mat
	frame.position = Vector3(0.0, 1.32, 0.0)
	root_n.add_child(frame)

	var glass: MeshInstance3D = MeshInstance3D.new()
	var gb: BoxMesh = BoxMesh.new()
	gb.size = Vector3(1.32, 2.18, 0.26)
	glass.mesh = gb
	glass.material_override = glass_mat
	glass.position = Vector3(0.0, 1.32, 0.0)
	root_n.add_child(glass)


func _build_mirage_hazard(center: Vector3, radius: float, glow_mat: Material) -> void:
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
	var mirage_mat: StandardMaterial3D = StandardMaterial3D.new()
	mirage_mat.albedo_color = Color("#B54CE8")
	mirage_mat.emission_enabled = true
	mirage_mat.emission = Color("#FF5CE1") * 0.55
	pool.material_override = mirage_mat
	pool.position = center + Vector3(0.0, 0.02, 0.0)
	add_child(pool)

	# Floating diamond illusion prisms inside the mirage ring
	for off: Vector3 in [Vector3(0.0, 0.42, 0.0), Vector3(-0.62, 0.30, 0.42), Vector3(0.62, 0.30, -0.42)]:
		var sp: MeshInstance3D = MeshInstance3D.new()
		var pr: PrismMesh = PrismMesh.new()
		pr.size = Vector3(0.36, 0.58, 0.36)
		sp.mesh = pr
		sp.material_override = glow_mat
		sp.position = center + off
		sp.rotation_degrees = Vector3(0.0, 35.0, 0.0)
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
			illusion_hazard_touched.emit(10)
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
