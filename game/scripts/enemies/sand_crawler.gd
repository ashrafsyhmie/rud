class_name SandCrawler
extends AngryCarrot

## Lost Temple fast desert scarab (`docs/WORLD_DESIGN.md`: Sand Crawler).
## Armored golden-bronze beetle with snapping mandibles that scurries quickly across sandstone floors.

var _scurry_clock: float = 0.0
var _shell_mesh: MeshInstance3D
var _mat_shell: StandardMaterial3D


func _ready() -> void:
	max_hp = 35
	contact_damage = 12
	xp_reward = 30
	patrol_radius = 4.2
	aggro_range = 8.6
	attack_range = 2.8
	chase_speed = 4.9
	lunge_speed = 9.8
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	if ai_enabled and (state == State.PATROL or state == State.CHASE):
		_scurry_clock += delta * (14.0 if state == State.CHASE else 7.0)
		_visual_root.rotation_degrees.z = sin(_scurry_clock) * 7.5
	else:
		_visual_root.rotation_degrees.z = lerpf(_visual_root.rotation_degrees.z, 0.0, 10.0 * delta)

	if _flash_timer > 0.0:
		if is_instance_valid(_shell_mesh):
			_shell_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_shell_mesh):
			_shell_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_shell_mesh):
			_shell_mesh.material_override = _mat_shell


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 0.90
	col.shape = cap
	col.position = Vector3(0.0, 0.45, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_shell = StandardMaterial3D.new()
	_mat_shell.albedo_color = Color("#C98A32")
	_mat_shell.roughness = 0.65

	var mat_dark: StandardMaterial3D = StandardMaterial3D.new()
	mat_dark.albedo_color = Color("#4A321F")
	mat_dark.roughness = 0.85

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#5DD4D6")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#5DD4D6") * 0.7

	_mat_orange = _mat_shell
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FFE066")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Domed desert-gold scarab carapace
	_shell_mesh = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.46
	sph.height = 0.62
	_shell_mesh.mesh = sph
	_shell_mesh.scale = Vector3(1.0, 0.88, 1.32)
	_shell_mesh.material_override = _mat_shell
	_shell_mesh.position = Vector3(0.0, 0.36, 0.04)
	_visual_root.add_child(_shell_mesh)

	# Curved mandibles & glowing cyan eyes
	for side: float in [-1.0, 1.0]:
		var mand: MeshInstance3D = MeshInstance3D.new()
		var mb: BoxMesh = BoxMesh.new()
		mb.size = Vector3(0.10, 0.08, 0.36)
		mand.mesh = mb
		mand.material_override = mat_dark
		mand.position = Vector3(side * 0.18, 0.24, -0.58)
		mand.rotation_degrees.y = -side * 18.0
		_visual_root.add_child(mand)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.07
		es.height = 0.14
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.16, 0.44, -0.44)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.45, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.4
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.62
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.42, -0.35)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
