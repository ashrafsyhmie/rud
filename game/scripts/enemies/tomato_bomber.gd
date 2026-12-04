class_name TomatoBomber
extends AngryCarrot

## Chaotic Backyard telegraphed long-reach bouncy tomato (`docs/WORLD_DESIGN.md` & `docs/ENEMY_DESIGN.md`: Tomato Bomber).
## Swells bright golden-orange during telegraph and hurls forward in a juicy cartoon splat lunge!

var _puff_clock: float = 0.0
var _fruit_mesh: MeshInstance3D
var _mat_tomato: StandardMaterial3D


func _ready() -> void:
	max_hp = 32
	contact_damage = 12
	xp_reward = 30
	patrol_radius = 3.6
	aggro_range = 8.8
	attack_range = 3.8
	chase_speed = 3.8
	lunge_speed = 9.8
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_puff_clock += delta * 7.5
	if state == State.TELEGRAPH:
		var swell: float = 1.15 + sin(_puff_clock * 2.5) * 0.12
		_visual_root.scale = Vector3.ONE * swell
	else:
		_visual_root.scale = Vector3.ONE

	if _flash_timer > 0.0:
		if is_instance_valid(_fruit_mesh):
			_fruit_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_fruit_mesh):
			_fruit_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_fruit_mesh):
			_fruit_mesh.material_override = _mat_tomato


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.46
	cap.height = 1.05
	col.shape = cap
	col.position = Vector3(0.0, 0.54, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_tomato = StandardMaterial3D.new()
	_mat_tomato.albedo_color = Color("#E84338")
	_mat_tomato.roughness = 0.36

	var mat_stem: StandardMaterial3D = StandardMaterial3D.new()
	mat_stem.albedo_color = Color("#4E8E33")

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#241B14")

	_mat_orange = _mat_tomato
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#F7C25A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.65

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	_fruit_mesh = MeshInstance3D.new()
	var fs: SphereMesh = SphereMesh.new()
	fs.radius = 0.48
	fs.height = 0.86
	_fruit_mesh.mesh = fs
	_fruit_mesh.material_override = _mat_tomato
	_fruit_mesh.position = Vector3(0.0, 0.46, 0.0)
	_visual_root.add_child(_fruit_mesh)

	# Leafy green tomato calyx star on top
	for i: int in range(4):
		var ang: float = float(i) * (PI * 0.5)
		var leaf: MeshInstance3D = MeshInstance3D.new()
		var lb: BoxMesh = BoxMesh.new()
		lb.size = Vector3(0.36, 0.08, 0.12)
		leaf.mesh = lb
		leaf.material_override = mat_stem
		leaf.position = Vector3(cos(ang) * 0.12, 0.90, sin(ang) * 0.12)
		leaf.rotation.y = ang
		_visual_root.add_child(leaf)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.075
		es.height = 0.15
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.15, 0.52, -0.44)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.54, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 7.2
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.68
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.48, -0.28)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
