class_name PuzzleMimic
extends AngryCarrot

## Lost Temple goofy treasure-chest mimic (`docs/WORLD_DESIGN.md`: Puzzle Mimic).
## Chomps its wooden-gold chest lid open during telegraph/attack and reduces hits by 3 armor.

var _lid_pivot: Node3D
var _base_mesh: MeshInstance3D
var _lid_mesh: MeshInstance3D
var _mat_chest: StandardMaterial3D
var _chomp_clock: float = 0.0


func _ready() -> void:
	max_hp = 45
	contact_damage = 15
	xp_reward = 40
	armor_reduction = 3
	patrol_radius = 2.6
	aggro_range = 7.6
	attack_range = 2.6
	chase_speed = 3.5
	lunge_speed = 8.4
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	if _lid_pivot != null:
		if state == State.TELEGRAPH:
			_lid_pivot.rotation_degrees.x = lerpf(_lid_pivot.rotation_degrees.x, 48.0, 14.0 * delta)
		elif state == State.ATTACK:
			_chomp_clock += delta * 24.0
			_lid_pivot.rotation_degrees.x = 12.0 + absf(sin(_chomp_clock)) * 34.0
		elif state == State.CHASE:
			_chomp_clock += delta * 9.0
			_lid_pivot.rotation_degrees.x = 8.0 + absf(sin(_chomp_clock)) * 18.0
		else:
			_lid_pivot.rotation_degrees.x = lerpf(_lid_pivot.rotation_degrees.x, 4.0, 8.0 * delta)

	if _flash_timer > 0.0:
		_set_chest_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_chest_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_chest_override(null)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.46
	cap.height = 1.05
	col.shape = cap
	col.position = Vector3(0.0, 0.52, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_chest = StandardMaterial3D.new()
	_mat_chest.albedo_color = Color("#7A4C2A")
	_mat_chest.roughness = 0.82

	var mat_gold: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold.albedo_color = Color("#F7C25A")
	mat_gold.roughness = 0.48

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#A07BEF")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#A07BEF") * 0.85

	var mat_tooth: StandardMaterial3D = StandardMaterial3D.new()
	mat_tooth.albedo_color = Color("#FFF8E6")

	_mat_orange = _mat_chest
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#EF8D3A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#F7C25A") * 0.5

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Chest bottom box + gold clasp
	_base_mesh = MeshInstance3D.new()
	var bb: BoxMesh = BoxMesh.new()
	bb.size = Vector3(0.92, 0.50, 0.72)
	_base_mesh.mesh = bb
	_base_mesh.material_override = _mat_chest
	_base_mesh.position = Vector3(0.0, 0.28, 0.0)
	_visual_root.add_child(_base_mesh)

	var clasp: MeshInstance3D = MeshInstance3D.new()
	var cb: BoxMesh = BoxMesh.new()
	cb.size = Vector3(0.20, 0.22, 0.08)
	clasp.mesh = cb
	clasp.material_override = mat_gold
	clasp.position = Vector3(0.0, 0.48, -0.37)
	_visual_root.add_child(clasp)

	# Goofy white blocky teeth peeking out front
	for tx: float in [-0.26, -0.09, 0.09, 0.26]:
		var tooth: MeshInstance3D = MeshInstance3D.new()
		var tb: BoxMesh = BoxMesh.new()
		tb.size = Vector3(0.10, 0.12, 0.08)
		tooth.mesh = tb
		tooth.material_override = mat_tooth
		tooth.position = Vector3(tx, 0.55, -0.32)
		_visual_root.add_child(tooth)

	# Hinged chest lid pivot at back (+Z)
	_lid_pivot = Node3D.new()
	_lid_pivot.position = Vector3(0.0, 0.54, 0.34)
	_visual_root.add_child(_lid_pivot)

	_lid_mesh = MeshInstance3D.new()
	var lb: BoxMesh = BoxMesh.new()
	lb.size = Vector3(0.96, 0.28, 0.76)
	_lid_mesh.mesh = lb
	_lid_mesh.material_override = _mat_chest
	_lid_mesh.position = Vector3(0.0, 0.14, -0.34)
	_lid_pivot.add_child(_lid_mesh)

	# Glowing purple eyes under the lid
	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.085
		es.height = 0.17
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.20, 0.58, -0.22)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.52, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 7.4
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.68
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.52, -0.26)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_chest_override(mat: Material) -> void:
	if is_instance_valid(_base_mesh):
		_base_mesh.material_override = mat if mat != null else _mat_chest
	if is_instance_valid(_lid_mesh):
		_lid_mesh.material_override = mat if mat != null else _mat_chest
