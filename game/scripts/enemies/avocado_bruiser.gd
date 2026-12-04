class_name AvocadoBruiser
extends AngryCarrot

## Tankier Backyard veggie enemy powered by `avocado_by_sugamo.glb`.
## Reuses AngryCarrot's 7-state machine (IDLE, PATROL, CHASE, TELEGRAPH, ATTACK, RECOVER, DEFEATED)
## with higher HP (45), heavier belly-slam knockback, and +35 XP reward.

const AVOCADO_GLB_PATH: String = "res://assets/models/avocado_by_sugamo.glb"
const AVOCADO_SCALE: float = 3.2
const AVOCADO_FOOT_OFFSET_Y: float = 0.23 * AVOCADO_SCALE

var _avocado_meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	max_hp = 45
	contact_damage = 15
	xp_reward = 35
	patrol_radius = 2.8
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return
	if _flash_timer > 0.0:
		_apply_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_apply_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_apply_override(null)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.25
	col.shape = cap
	col.position = Vector3(0.0, 0.62, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_orange = StandardMaterial3D.new()
	_mat_orange.albedo_color = Color("#4BB150")

	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FFD15C")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#E8873C") * 0.45

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF1D6")

	# Dummy hidden _body_mesh so parent state transitions never null-deref
	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	if ResourceLoader.exists(AVOCADO_GLB_PATH):
		var packed: PackedScene = load(AVOCADO_GLB_PATH) as PackedScene
		if packed != null:
			var avo_inst: Node3D = packed.instantiate() as Node3D
			avo_inst.name = "AvocadoModel"
			avo_inst.scale = Vector3.ONE * AVOCADO_SCALE
			avo_inst.position = Vector3(0.0, AVOCADO_FOOT_OFFSET_Y, 0.0)
			# Align Avocado's eyes, mouth & seed pit toward -Z forward
			avo_inst.rotation_degrees.y = 125.0
			_visual_root.add_child(avo_inst)
			_collect_avocado_meshes(avo_inst)

	# Hurtbox on OrdinaryEnemy layer (bit 4)
	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.62, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	# Belly-slam Attack Hitbox (masks Layer 2 = Player)
	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 7.5
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.66
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.62, -0.25)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _collect_avocado_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		_avocado_meshes.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_avocado_meshes(child)


func _apply_override(mat: Material) -> void:
	for mi: MeshInstance3D in _avocado_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
