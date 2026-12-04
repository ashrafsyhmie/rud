class_name WalkingFlask
extends AngryCarrot

## Mad Laboratory goofy conical beaker on stubby lab legs (`docs/WORLD_DESIGN.md`: Walking Flask).
## Filled with glowing magenta-purple potion that sloshes as it waddles toward RUD.

var _waddle_clock: float = 0.0
var _flask_mesh: MeshInstance3D
var _mat_potion: StandardMaterial3D


func _ready() -> void:
	max_hp = 42
	contact_damage = 15
	xp_reward = 40
	patrol_radius = 3.2
	aggro_range = 8.2
	attack_range = 2.9
	chase_speed = 4.2
	lunge_speed = 9.0
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	if ai_enabled and (state == State.PATROL or state == State.CHASE):
		_waddle_clock += delta * (11.0 if state == State.CHASE else 6.0)
		_visual_root.rotation_degrees.z = sin(_waddle_clock) * 10.0
	else:
		_visual_root.rotation_degrees.z = lerpf(_visual_root.rotation_degrees.z, 0.0, 10.0 * delta)

	if _flash_timer > 0.0:
		if is_instance_valid(_flask_mesh):
			_flask_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_flask_mesh):
			_flask_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_flask_mesh):
			_flask_mesh.material_override = _mat_potion


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.25
	col.shape = cap
	col.position = Vector3(0.0, 0.62, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_potion = StandardMaterial3D.new()
	_mat_potion.albedo_color = Color("#A07BEF")
	_mat_potion.roughness = 0.28
	_mat_potion.emission_enabled = true
	_mat_potion.emission = Color("#A07BEF") * 0.45

	var mat_glass: StandardMaterial3D = StandardMaterial3D.new()
	mat_glass.albedo_color = Color("#D6F2FF")
	mat_glass.roughness = 0.20

	var mat_cork: StandardMaterial3D = StandardMaterial3D.new()
	mat_cork.albedo_color = Color("#B5804A")
	mat_cork.roughness = 0.88

	var mat_metal: StandardMaterial3D = StandardMaterial3D.new()
	mat_metal.albedo_color = Color("#5A6875")
	mat_metal.roughness = 0.55

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#FFF8E6")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#5DD4D6") * 0.7

	_mat_orange = _mat_potion
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#FF6B6B") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Erlenmeyer conical potion body
	_flask_mesh = MeshInstance3D.new()
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.16
	cone.bottom_radius = 0.44
	cone.height = 0.72
	cone.radial_segments = 14
	_flask_mesh.mesh = cone
	_flask_mesh.material_override = _mat_potion
	_flask_mesh.position = Vector3(0.0, 0.56, 0.0)
	_visual_root.add_child(_flask_mesh)

	# Glass neck & cork stopper
	var neck: MeshInstance3D = MeshInstance3D.new()
	var nc: CylinderMesh = CylinderMesh.new()
	nc.top_radius = 0.15
	nc.bottom_radius = 0.15
	nc.height = 0.30
	neck.mesh = nc
	neck.material_override = mat_glass
	neck.position = Vector3(0.0, 1.04, 0.0)
	_visual_root.add_child(neck)

	var cork: MeshInstance3D = MeshInstance3D.new()
	var ck: CylinderMesh = CylinderMesh.new()
	ck.top_radius = 0.17
	ck.bottom_radius = 0.13
	ck.height = 0.16
	cork.mesh = ck
	cork.material_override = mat_cork
	cork.position = Vector3(0.0, 1.24, 0.0)
	_visual_root.add_child(cork)

	# Stubby metal legs & glowing eyes
	for side: float in [-1.0, 1.0]:
		var leg: MeshInstance3D = MeshInstance3D.new()
		var lb: BoxMesh = BoxMesh.new()
		lb.size = Vector3(0.14, 0.24, 0.20)
		leg.mesh = lb
		leg.material_override = mat_metal
		leg.position = Vector3(side * 0.20, 0.12, 0.0)
		_visual_root.add_child(leg)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.07
		es.height = 0.14
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.13, 0.62, -0.32)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.62, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 7.0
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.64
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.56, -0.26)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
