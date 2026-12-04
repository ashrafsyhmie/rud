class_name FrostBat
extends AngryCarrot

## Frozen Kingdom fast hovering ice-winged bat (`docs/WORLD_DESIGN.md`: Frost Bat).
## Flaps translucent frost wings and swoops in with a long-reach aerial dash!

var _flap_clock: float = 0.0
var _wing_l: Node3D
var _wing_r: Node3D
var _core_mesh: MeshInstance3D
var _mat_bat: StandardMaterial3D


func _ready() -> void:
	max_hp = 34
	contact_damage = 14
	xp_reward = 40
	patrol_radius = 4.0
	aggro_range = 9.2
	attack_range = 4.0
	chase_speed = 4.4
	lunge_speed = 10.2
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_flap_clock += delta * (15.0 if state == State.CHASE else 9.5)
	if ai_enabled:
		_visual_root.position.y = 0.65 + sin(_flap_clock * 0.5) * 0.16
		var flap_ang: float = sin(_flap_clock) * 0.55
		if _wing_l != null:
			_wing_l.rotation.z = flap_ang
		if _wing_r != null:
			_wing_r.rotation.z = -flap_ang

	if _flash_timer > 0.0:
		if is_instance_valid(_core_mesh):
			_core_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_core_mesh):
			_core_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_core_mesh):
			_core_mesh.material_override = _mat_bat


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.25
	col.shape = cap
	col.position = Vector3(0.0, 0.72, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	_visual_root.position = Vector3(0.0, 0.65, 0.0)
	add_child(_visual_root)

	_mat_bat = StandardMaterial3D.new()
	_mat_bat.albedo_color = Color("#4B6BA8")
	_mat_bat.roughness = 0.48

	var mat_wing: StandardMaterial3D = StandardMaterial3D.new()
	mat_wing.albedo_color = Color("#8CE0FF")
	mat_wing.emission_enabled = true
	mat_wing.emission = Color("#5DD4D6") * 0.45

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#F7C25A")
	mat_eye.emission_enabled = true
	mat_eye.emission = Color("#F7C25A") * 0.85

	_mat_orange = _mat_bat
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.60

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	_core_mesh = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.34
	sph.height = 0.66
	_core_mesh.mesh = sph
	_core_mesh.material_override = _mat_bat
	_visual_root.add_child(_core_mesh)

	# Pointed bat ears & glowing amber eyes
	for side: float in [-1.0, 1.0]:
		var ear: MeshInstance3D = MeshInstance3D.new()
		var ep: PrismMesh = PrismMesh.new()
		ep.size = Vector3(0.16, 0.28, 0.12)
		ear.mesh = ep
		ear.material_override = _mat_bat
		ear.position = Vector3(side * 0.18, 0.36, -0.05)
		_visual_root.add_child(ear)

		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.07
		es.height = 0.14
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.13, 0.08, -0.30)
		_visual_root.add_child(eye)

	# Flapping crystalline frost wings
	_wing_l = Node3D.new()
	_wing_l.position = Vector3(-0.28, 0.05, 0.0)
	_visual_root.add_child(_wing_l)
	var wl_mesh: MeshInstance3D = MeshInstance3D.new()
	var wbox: BoxMesh = BoxMesh.new()
	wbox.size = Vector3(0.62, 0.06, 0.36)
	wl_mesh.mesh = wbox
	wl_mesh.material_override = mat_wing
	wl_mesh.position = Vector3(-0.28, 0.0, 0.0)
	_wing_l.add_child(wl_mesh)

	_wing_r = Node3D.new()
	_wing_r.position = Vector3(0.28, 0.05, 0.0)
	_visual_root.add_child(_wing_r)
	var wr_mesh: MeshInstance3D = MeshInstance3D.new()
	wr_mesh.mesh = wbox
	wr_mesh.material_override = mat_wing
	wr_mesh.position = Vector3(0.28, 0.0, 0.0)
	_wing_r.add_child(wr_mesh)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.72, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.8
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.68
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.68, -0.28)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
