class_name PumpkinKingActor
extends StaticBody3D

## Pumpkin King 3D visual actor powered by `kabocha_by_sugamo.glb` (with procedural fallback).
## Intentionally has NO Hurtbox3D so ordinary weapon hits never damage the boss (FR-04).
## Plays purely visual Ground Slam / Roll Lunge retaliations on wrong answers or timeouts.

const KABOCHA_GLB_PATH: String = "res://assets/models/kabocha_by_sugamo.glb"
const KABOCHA_SCALE: float = 2.15
const KABOCHA_FOOT_OFFSET_Y: float = 0.66 * KABOCHA_SCALE

var reduced_motion: bool = false

var _visual_root: Node3D
var _mesh_nodes: Array[MeshInstance3D] = []
var _mat_hit: StandardMaterial3D
var _mat_slam: StandardMaterial3D

var _idle_clock: float = 0.0
var _anim_mode: String = "idle"
var _anim_timer: float = 0.0


func _ready() -> void:
	collision_layer = 1 # Solid obstacle only; never Layer 3 (OrdinaryEnemy)
	collision_mask = 0
	_build_pumpkin_king_visuals()


func _process(delta: float) -> void:
	if _anim_mode == "defeated":
		_anim_timer = maxf(0.0, _anim_timer - delta)
		var s: float = clampf(0.25 + 0.75 * (_anim_timer / 0.8), 0.25, 1.0)
		_visual_root.scale = Vector3(s, s * 0.65, s)
		return

	if _anim_timer > 0.0:
		_anim_timer = maxf(0.0, _anim_timer - delta)
		if _anim_mode == "hurt":
			var shake: float = 0.0 if reduced_motion else sin(_anim_timer * 42.0) * 0.16
			_visual_root.position = Vector3(shake, 0.18, 0.0)
		elif _anim_mode == "slam":
			var phase: float = 1.0 - (_anim_timer / 0.55)
			if not reduced_motion:
				var hop: float = sin(phase * PI) * 0.85
				var lunge: float = sin(phase * PI) * 1.15
				_visual_root.position = Vector3(0.0, hop, lunge)
				_visual_root.rotation_degrees.x = sin(phase * TAU) * 14.0
		if _anim_timer <= 0.0:
			_anim_mode = "idle"
			_visual_root.position = Vector3.ZERO
			_visual_root.rotation = Vector3.ZERO
			_set_mesh_override(null)
		return

	if not reduced_motion:
		_idle_clock += delta * 2.2
		_visual_root.scale = Vector3(
			1.0 + sin(_idle_clock) * 0.03,
			1.0 - sin(_idle_clock) * 0.03,
			1.0 + sin(_idle_clock) * 0.03
		)
	else:
		_visual_root.scale = Vector3.ONE


func play_hurt_reaction() -> void:
	_anim_mode = "hurt"
	_anim_timer = 0.35
	_set_mesh_override(_mat_hit)


func play_retaliation_slam() -> void:
	_anim_mode = "slam"
	_anim_timer = 0.55
	_set_mesh_override(_mat_slam)


func play_defeat() -> void:
	_anim_mode = "defeated"
	_anim_timer = 0.80
	_set_mesh_override(null)


func reset_visuals() -> void:
	_anim_mode = "idle"
	_anim_timer = 0.0
	_visual_root.position = Vector3.ZERO
	_visual_root.rotation = Vector3.ZERO
	_visual_root.scale = Vector3.ONE
	_set_mesh_override(null)
	update_hp_ratio(1.0)


func update_hp_ratio(_ratio: float) -> void:
	pass


func _set_mesh_override(mat: Material) -> void:
	for mi: MeshInstance3D in _mesh_nodes:
		if is_instance_valid(mi):
			mi.material_override = mat


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_mesh_nodes.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes(child)


func _build_pumpkin_king_visuals() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var sphere_col: SphereShape3D = SphereShape3D.new()
	sphere_col.radius = 1.35
	col.shape = sphere_col
	col.position = Vector3(0.0, 1.35, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF1D6")

	_mat_slam = StandardMaterial3D.new()
	_mat_slam.albedo_color = Color("#FF5238")

	if ResourceLoader.exists(KABOCHA_GLB_PATH):
		var packed: PackedScene = load(KABOCHA_GLB_PATH) as PackedScene
		if packed != null:
			var kabocha_inst: Node3D = packed.instantiate() as Node3D
			kabocha_inst.name = "KabochaModel"
			kabocha_inst.scale = Vector3.ONE * KABOCHA_SCALE
			kabocha_inst.position = Vector3(0.0, KABOCHA_FOOT_OFFSET_Y, 0.0)
			# Slight yaw adjustment so Kabocha's face looks directly down +Z toward the arena entrance
			kabocha_inst.rotation_degrees.y = -18.0
			_visual_root.add_child(kabocha_inst)
			_collect_meshes(kabocha_inst)
			return

	# Procedural fallback if GLB is removed
	var mat_pumpkin: StandardMaterial3D = StandardMaterial3D.new()
	mat_pumpkin.albedo_color = Color("#E87722")
	mat_pumpkin.roughness = 0.78

	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	var body_sphere: SphereMesh = SphereMesh.new()
	body_sphere.radius = 1.45
	body_sphere.height = 2.35
	body_mesh.mesh = body_sphere
	body_mesh.material_override = mat_pumpkin
	body_mesh.position = Vector3(0.0, 1.22, 0.0)
	_visual_root.add_child(body_mesh)
	_mesh_nodes.append(body_mesh)
