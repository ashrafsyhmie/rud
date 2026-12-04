class_name BackyardSlice
extends Node3D

## Chaotic Backyard handcrafted vertical-slice level:
## Spawn near Treehouse -> Garden path with Angry Carrots -> Pre-Arena Checkpoint -> Pumpkin King Arena -> Exit Gate.

signal checkpoint_reached(message: String)
signal exit_portal_entered()
signal hazard_touched(damage: int)

@export var player_scene: PackedScene
@export var carrot_scene: PackedScene
@export var avocado_scene: PackedScene
@export var boss_arena_scene: PackedScene

var player: PlayerRud
var boss_controller: BossEncounterController

var _spawn_point: Vector3 = Vector3(0.0, 0.2, 14.0)
var _checkpoint_pos: Vector3 = Vector3(0.0, 0.2, 14.0)
var _checkpoint_activated: bool = false
var _exit_unlocked: bool = false
var _exit_gate_mesh: MeshInstance3D
var _exit_mat_locked: StandardMaterial3D
var _exit_mat_open: StandardMaterial3D


func _ready() -> void:
	_build_lighting_and_sky()
	_build_backyard_geometry()
	_spawn_actors()


func unlock_exit_portal() -> void:
	_exit_unlocked = true
	if _exit_gate_mesh != null:
		_exit_gate_mesh.material_override = _exit_mat_open


func respawn_player_at_checkpoint() -> void:
	if player != null:
		player.reset_at_position(_checkpoint_pos)


func update_carrot_speeds(multiplier: float) -> void:
	for child: Node in get_children():
		if child is AngryCarrot:
			(child as AngryCarrot).speed_multiplier = multiplier


func set_enemy_ai_enabled(enabled: bool) -> void:
	for child: Node in get_children():
		if child is AngryCarrot:
			(child as AngryCarrot).ai_enabled = enabled


func get_boss_warp_position() -> Vector3:
	if boss_controller != null:
		return boss_controller.position + Vector3(0.0, 0.65, 7.2)
	return _checkpoint_pos


func _build_lighting_and_sky() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#80B9D8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFF1D6")
	env.ambient_light_energy = 0.46
	env_node.environment = env
	add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#FFF6E3")
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	add_child(sun)


func _build_backyard_geometry() -> void:
	var mat_grass: StandardMaterial3D = _mat(Color("#6EB34D"))
	var mat_fence: StandardMaterial3D = _mat(Color("#8B6242"))
	var mat_stone: StandardMaterial3D = _mat(Color("#B5ACA0"))
	var mat_soil: StandardMaterial3D = _mat(Color("#654B38"))
	var mat_trunk: StandardMaterial3D = _mat(Color("#725036"))
	var mat_canopy: StandardMaterial3D = _mat(Color("#486B45"))
	var mat_gold: StandardMaterial3D = _mat(Color("#E9B949"))

	# Main grass ground + static collider
	var ground_body: StaticBody3D = StaticBody3D.new()
	ground_body.collision_layer = 1
	var ground_col: CollisionShape3D = CollisionShape3D.new()
	var ground_box: BoxShape3D = BoxShape3D.new()
	ground_box.size = Vector3(28.0, 1.0, 56.0)
	ground_col.shape = ground_box
	ground_col.position = Vector3(0.0, -0.5, -6.0)
	ground_body.add_child(ground_col)

	var ground_mesh: MeshInstance3D = MeshInstance3D.new()
	var gm_box: BoxMesh = BoxMesh.new()
	gm_box.size = Vector3(28.0, 1.0, 56.0)
	ground_mesh.mesh = gm_box
	ground_mesh.material_override = mat_grass
	ground_mesh.position = Vector3(0.0, -0.5, -6.0)
	ground_body.add_child(ground_mesh)
	add_child(ground_body)

	# Perimeter wooden garden fences
	_add_wall(Vector3(-13.5, 1.1, -6.0), Vector3(0.6, 2.2, 56.0), mat_fence)
	_add_wall(Vector3(13.5, 1.1, -6.0), Vector3(0.6, 2.2, 56.0), mat_fence)
	_add_wall(Vector3(0.0, 1.1, 21.5), Vector3(27.6, 2.2, 0.6), mat_fence)
	_add_wall(Vector3(0.0, 1.1, -33.5), Vector3(27.6, 2.2, 0.6), mat_fence)

	# Treehouse landmark near spawn (visual landmark only — no scope-creep crafting)
	_add_wall(Vector3(-7.5, 2.5, 16.5), Vector3(2.2, 5.0, 2.2), mat_trunk)
	_add_wall(Vector3(-7.5, 5.2, 16.5), Vector3(4.6, 2.4, 4.2), mat_fence)
	_add_wall(Vector3(-7.5, 7.2, 16.5), Vector3(6.8, 2.8, 6.8), mat_canopy)

	# Raised vegetable garden beds flanking the path
	for z_pos: float in [9.0, 1.5, -6.0]:
		_add_wall(Vector3(-7.2, 0.35, z_pos), Vector3(4.4, 0.7, 3.6), mat_soil)
		_add_wall(Vector3(7.2, 0.35, z_pos), Vector3(4.4, 0.7, 3.6), mat_soil)

	# Stepping stones leading from spawn (+14) to Boss Arena (-19) using normalized rock_1.glb slabs
	for i: int in range(14):
		var x_wobble: float = sin(float(i) * 0.8) * 0.65
		var s_pos: Vector3 = Vector3(x_wobble, 0.0, 13.0 - float(i) * 2.1)
		if not _place_env_prop("rock_1.glb", s_pos, 0.42, float(i * 37)):
			var stone: MeshInstance3D = MeshInstance3D.new()
			var s_cyl: CylinderMesh = CylinderMesh.new()
			s_cyl.top_radius = 0.75
			s_cyl.bottom_radius = 0.80
			s_cyl.height = 0.08
			stone.mesh = s_cyl
			stone.material_override = mat_stone
			stone.position = s_pos + Vector3(0.0, 0.04, 0.0)
			add_child(stone)

	_populate_backyard_nature_props()

	# Pre-boss garden arch & Checkpoint trigger at Z = -10.5
	_add_wall(Vector3(-3.2, 1.6, -10.5), Vector3(0.5, 3.2, 0.5), mat_fence)
	_add_wall(Vector3(3.2, 1.6, -10.5), Vector3(0.5, 3.2, 0.5), mat_fence)
	var arch_top: MeshInstance3D = MeshInstance3D.new()
	var arch_box: BoxMesh = BoxMesh.new()
	arch_box.size = Vector3(7.2, 0.45, 0.6)
	arch_top.mesh = arch_box
	arch_top.material_override = mat_gold
	arch_top.position = Vector3(0.0, 3.3, -10.5)
	add_child(arch_top)

	var cp_area: Area3D = Area3D.new()
	cp_area.collision_layer = 16
	cp_area.collision_mask = 2
	cp_area.position = Vector3(0.0, 1.0, -10.5)
	var cp_col: CollisionShape3D = CollisionShape3D.new()
	var cp_box: BoxShape3D = BoxShape3D.new()
	cp_box.size = Vector3(6.4, 2.5, 1.5)
	cp_col.shape = cp_box
	cp_area.add_child(cp_col)
	cp_area.body_entered.connect(_on_checkpoint_entered)
	add_child(cp_area)

	# Exit Portal behind Boss Arena at Z = -30.5
	_exit_mat_locked = _mat(Color("#654B38"))
	_exit_mat_open = StandardMaterial3D.new()
	_exit_mat_open.albedo_color = Color("#7BC043")
	_exit_mat_open.emission_enabled = true
	_exit_mat_open.emission = Color("#7BC043") * 0.55

	_exit_gate_mesh = MeshInstance3D.new()
	var portal_box: BoxMesh = BoxMesh.new()
	portal_box.size = Vector3(3.4, 3.2, 0.45)
	_exit_gate_mesh.mesh = portal_box
	_exit_gate_mesh.material_override = _exit_mat_locked
	_exit_gate_mesh.position = Vector3(0.0, 1.6, -30.5)
	add_child(_exit_gate_mesh)

	var exit_area: Area3D = Area3D.new()
	exit_area.collision_layer = 16
	exit_area.collision_mask = 2
	exit_area.position = Vector3(0.0, 1.5, -30.0)
	var exit_col: CollisionShape3D = CollisionShape3D.new()
	var exit_shape: BoxShape3D = BoxShape3D.new()
	exit_shape.size = Vector3(3.6, 3.0, 2.0)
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
		Vector3(-1.8, 0.1, 7.2),
		Vector3(2.1, 0.1, 1.2),
	]
	for pos: Vector3 in carrot_positions:
		var carrot: AngryCarrot = null
		if carrot_scene != null:
			carrot = carrot_scene.instantiate() as AngryCarrot
		if carrot == null:
			carrot = AngryCarrot.new()
		carrot.position = pos
		carrot.target_player = player
		add_child(carrot)

	# Full Chaotic Backyard 4-enemy roster (`docs/WORLD_DESIGN.md`) + bonus Avocado Bruiser!
	var m_slime: MushroomSlime = MushroomSlime.new()
	m_slime.position = Vector3(-2.1, 0.1, -2.4)
	m_slime.target_player = player
	add_child(m_slime)

	var tomato: TomatoBomber = TomatoBomber.new()
	tomato.position = Vector3(2.2, 0.1, -4.8)
	tomato.target_player = player
	add_child(tomato)

	var potato: PotatoKnight = PotatoKnight.new()
	potato.position = Vector3(-1.8, 0.1, -8.0)
	potato.target_player = player
	add_child(potato)

	var avo: AvocadoBruiser = (avocado_scene.instantiate() as AvocadoBruiser) if avocado_scene != null else AvocadoBruiser.new()
	avo.position = Vector3(1.8, 0.1, -8.0)
	avo.target_player = player
	add_child(avo)

	if boss_arena_scene != null:
		boss_controller = boss_arena_scene.instantiate() as BossEncounterController
	if boss_controller == null:
		boss_controller = BossEncounterController.new()
	boss_controller.position = Vector3(0.0, 0.0, -20.5)
	add_child(boss_controller)


func _on_checkpoint_entered(body: Node3D) -> void:
	if body is PlayerRud and not _checkpoint_activated:
		_checkpoint_activated = true
		_checkpoint_pos = Vector3(0.0, 0.2, -10.5)
		checkpoint_reached.emit("Garden Arch Checkpoint Saved! Step into the stone ring to challenge Pumpkin King.")


func _on_exit_entered(body: Node3D) -> void:
	if body is PlayerRud and _exit_unlocked:
		exit_portal_entered.emit()


func _add_wall(pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)


static func _mat(color: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.88
	return m


func _place_env_prop(file_name: String, pos: Vector3, uniform_scale: float = 1.0, yaw_deg: float = 0.0, solid_radius: float = 0.0) -> bool:
	var path: String = "res://assets/models/environment/" + file_name
	if not ResourceLoader.exists(path):
		return false
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return false
	var inst: Node3D = packed.instantiate() as Node3D
	inst.position = pos
	inst.scale = Vector3.ONE * uniform_scale
	inst.rotation_degrees.y = yaw_deg
	add_child(inst)

	if solid_radius > 0.01:
		var sb: StaticBody3D = StaticBody3D.new()
		sb.collision_layer = 1
		sb.position = pos + Vector3(0.0, 1.2, 0.0)
		var col: CollisionShape3D = CollisionShape3D.new()
		var cyl: CylinderShape3D = CylinderShape3D.new()
		cyl.radius = solid_radius
		cyl.height = 2.4
		col.shape = cyl
		sb.add_child(col)
		add_child(sb)
	return true


func _populate_backyard_nature_props() -> void:
	# Stylized trees framing the yard perimeter & boss arena
	var trees: Array[Array] = [
		["tree_3.glb", Vector3(9.8, 0.0, 16.2), 0.72, 25.0, 0.65],
		["tree_1.glb", Vector3(-10.5, 0.0, 4.5), 0.68, -40.0, 0.55],
		["tree_2.glb", Vector3(10.6, 0.0, -3.5), 0.75, 110.0, 0.60],
		["tree_3.glb", Vector3(-9.8, 0.0, -16.5), 0.78, 65.0, 0.65],
		["tree_2.glb", Vector3(9.8, 0.0, -17.0), 0.76, -80.0, 0.60],
		["tree_1.glb", Vector3(-8.5, 0.0, -28.5), 0.72, 15.0, 0.55],
		["tree_3.glb", Vector3(8.5, 0.0, -28.5), 0.74, -135.0, 0.65],
	]
	for t: Array in trees:
		_place_env_prop(str(t[0]), t[1] as Vector3, float(t[2]), float(t[3]), float(t[4]))

	# Shrubs, stump, fallen logs, flower patches, ferns, and boulders
	var props: Array[Array] = [
		["log_3.glb", Vector3(-4.2, 0.0, 14.5), 0.85, 20.0, 0.75],
		["log_1.glb", Vector3(5.2, 0.0, 12.8), 0.75, -32.0, 0.0],
		["log_2.glb", Vector3(-4.8, 0.0, -3.2), 0.70, 75.0, 0.0],
		["bush_1.glb", Vector3(-11.4, 0.0, 12.0), 0.85, 0.0, 0.65],
		["bush_2.glb", Vector3(11.4, 0.0, 6.0), 0.85, 45.0, 0.65],
		["bush_3.glb", Vector3(-5.2, 0.0, -10.5), 0.78, 15.0, 0.60],
		["bush_1.glb", Vector3(5.2, 0.0, -10.5), 0.78, -25.0, 0.60],
		["plant_5.glb", Vector3(-7.2, 0.70, 9.0), 0.95, 10.0, 0.0],
		["plant_2.glb", Vector3(7.2, 0.70, 9.0), 0.90, -35.0, 0.0],
		["plant_1.glb", Vector3(-7.2, 0.70, 1.5), 0.95, 50.0, 0.0],
		["plant_5.glb", Vector3(7.2, 0.70, 1.5), 0.95, 120.0, 0.0],
		["plant_6.glb", Vector3(-7.2, 0.70, -6.0), 0.85, 0.0, 0.0],
		["plant_3.glb", Vector3(7.2, 0.70, -6.0), 0.90, -70.0, 0.0],
		["rock_2.glb", Vector3(-8.2, 0.0, -21.0), 0.55, 30.0, 0.95],
		["rock_4.glb", Vector3(8.4, 0.0, -21.5), 0.65, -50.0, 0.85],
		["rock_5.glb", Vector3(-5.5, 0.0, -27.5), 0.55, 85.0, 0.85],
		["rock_6.glb", Vector3(5.5, 0.0, -27.5), 0.48, -110.0, 0.85],
		["grass_2.glb", Vector3(-3.4, 0.0, 10.5), 2.2, 15.0, 0.0],
		["grass_2.glb", Vector3(3.6, 0.0, 4.2), 2.2, 85.0, 0.0],
		["grass_2.glb", Vector3(-3.8, 0.0, -7.8), 2.2, -45.0, 0.0],
		# Distant scenic low-poly mountain backdrop outside the fences
		["mounting_1.glb", Vector3(-20.0, -0.5, -43.0), 1.35, 15.0, 0.0],
		["mounting_2.glb", Vector3(4.0, -0.5, -46.0), 1.45, -10.0, 0.0],
		["mounting_3.glb", Vector3(25.0, -0.5, -42.0), 1.20, -35.0, 0.0],
	]
	for p: Array in props:
		_place_env_prop(str(p[0]), p[1] as Vector3, float(p[2]), float(p[3]), float(p[4]))
