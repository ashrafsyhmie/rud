class_name StoneMinion
extends AngryCarrot

## Forgotten Jungle armored golem (`docs/ENEMY_DESIGN.md`: "Jungle adds vine reach attacks and stone armor").
## Reduces incoming ordinary sword damage via `armor_reduction = 5` and rewards +45 XP.

const ROCK_GLB_PATH: String = "res://assets/models/environment/rock_4.glb"
const MOSS_GLB_PATH: String = "res://assets/models/environment/plant_6.glb"

var _stone_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	max_hp = 55
	contact_damage = 16
	xp_reward = 45
	armor_reduction = 5
	patrol_radius = 2.6
	aggro_range = 7.2
	attack_range = 2.4
	chase_speed = 3.1
	lunge_speed = 7.4
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return
	if _flash_timer > 0.0:
		_set_stone_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_stone_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_stone_override(_mat_orange)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.52
	cap.height = 1.35
	col.shape = cap
	col.position = Vector3(0.0, 0.68, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_orange = StandardMaterial3D.new()
	_mat_orange.albedo_color = Color("#7E868A")
	_mat_orange.roughness = 0.92

	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#5DD4D6")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#5DD4D6") * 0.45

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	if ResourceLoader.exists(ROCK_GLB_PATH):
		var rock_scene: PackedScene = load(ROCK_GLB_PATH) as PackedScene
		if rock_scene != null:
			var body_rock: Node3D = rock_scene.instantiate() as Node3D
			body_rock.scale = Vector3(0.58, 0.88, 0.58)
			body_rock.position = Vector3(0.0, 0.14, 0.0)
			_visual_root.add_child(body_rock)
			_collect_meshes(body_rock)
	else:
		var fb_rock: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.95, 1.10, 0.85)
		fb_rock.mesh = box
		fb_rock.material_override = _mat_orange
		fb_rock.position = Vector3(0.0, 0.65, 0.0)
		_visual_root.add_child(fb_rock)
		_stone_meshes.append(fb_rock)

	if ResourceLoader.exists(MOSS_GLB_PATH):
		var moss_scene: PackedScene = load(MOSS_GLB_PATH) as PackedScene
		if moss_scene != null:
			var crown: Node3D = moss_scene.instantiate() as Node3D
			crown.scale = Vector3.ONE * 0.72
			crown.position = Vector3(0.0, 1.18, 0.0)
			_visual_root.add_child(crown)

	# Stubby stone fists & glowing cyan rune eyes
	var mat_fist: StandardMaterial3D = StandardMaterial3D.new()
	mat_fist.albedo_color = Color("#697276")
	mat_fist.roughness = 0.90

	var mat_rune: StandardMaterial3D = StandardMaterial3D.new()
	mat_rune.albedo_color = Color("#5DD4D6")
	mat_rune.emission_enabled = true
	mat_rune.emission = Color("#5DD4D6") * 0.75

	for side: float in [-1.0, 1.0]:
		var fist: MeshInstance3D = MeshInstance3D.new()
		var fbox: BoxMesh = BoxMesh.new()
		fbox.size = Vector3(0.26, 0.34, 0.28)
		fist.mesh = fbox
		fist.material_override = mat_fist
		fist.position = Vector3(side * 0.62, 0.58, -0.14)
		_visual_root.add_child(fist)
		_stone_meshes.append(fist)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var ebox: BoxMesh = BoxMesh.new()
		ebox.size = Vector3(0.14, 0.08, 0.06)
		eye.mesh = ebox
		eye.material_override = mat_rune
		eye.position = Vector3(side * 0.19, 0.82, -0.52)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.68, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 8.2
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.70
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.64, -0.28)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)

	# Mossy stone-grey base tint so golems read clearly against pale path slabs
	_set_stone_override(_mat_orange)


func _collect_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_stone_meshes.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes(child)


func _set_stone_override(mat: Material) -> void:
	for mi: MeshInstance3D in _stone_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
