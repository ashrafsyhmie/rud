class_name FloatingEye
extends AngryCarrot

## Lost Temple hovering mystic eye (`docs/WORLD_DESIGN.md`: Floating Eye).
## Bobs smoothly above the temple tiles with an orbiting golden rune ring and long darting dash.

var _hover_clock: float = 0.0
var _orb_mesh: MeshInstance3D
var _ring_mesh: MeshInstance3D
var _mat_orb: StandardMaterial3D


func _ready() -> void:
	max_hp = 32
	contact_damage = 13
	xp_reward = 35
	patrol_radius = 3.8
	aggro_range = 9.0
	attack_range = 3.8
	chase_speed = 4.3
	lunge_speed = 10.0
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_hover_clock += delta * 3.8
	_visual_root.position.y = 0.32 + sin(_hover_clock) * 0.16
	if is_instance_valid(_ring_mesh):
		_ring_mesh.rotation_degrees.y += delta * 110.0
		_ring_mesh.rotation_degrees.z = sin(_hover_clock * 0.7) * 18.0

	if _flash_timer > 0.0:
		if is_instance_valid(_orb_mesh):
			_orb_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_orb_mesh):
			_orb_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_orb_mesh):
			_orb_mesh.material_override = _mat_orb


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.40
	cap.height = 1.20
	col.shape = cap
	col.position = Vector3(0.0, 0.60, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_orb = StandardMaterial3D.new()
	_mat_orb.albedo_color = Color("#FFF8E6")
	_mat_orb.roughness = 0.45

	var mat_iris: StandardMaterial3D = StandardMaterial3D.new()
	mat_iris.albedo_color = Color("#A07BEF")
	mat_iris.emission_enabled = true
	mat_iris.emission = Color("#A07BEF") * 0.65

	var mat_pupil: StandardMaterial3D = StandardMaterial3D.new()
	mat_pupil.albedo_color = Color("#2E1F14")

	var mat_ring: StandardMaterial3D = StandardMaterial3D.new()
	mat_ring.albedo_color = Color("#F7C25A")
	mat_ring.emission_enabled = true
	mat_ring.emission = Color("#EF8D3A") * 0.55

	_mat_orange = _mat_orb
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#FF6B6B") * 0.6

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#5DD4D6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Large hovering eyeball orb
	_orb_mesh = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.40
	sph.height = 0.80
	_orb_mesh.mesh = sph
	_orb_mesh.material_override = _mat_orb
	_orb_mesh.position = Vector3(0.0, 0.78, 0.0)
	_visual_root.add_child(_orb_mesh)

	var iris: MeshInstance3D = MeshInstance3D.new()
	var ic: CylinderMesh = CylinderMesh.new()
	ic.top_radius = 0.22
	ic.bottom_radius = 0.22
	ic.height = 0.08
	iris.mesh = ic
	iris.material_override = mat_iris
	iris.position = Vector3(0.0, 0.78, -0.37)
	iris.rotation_degrees.x = 90.0
	_visual_root.add_child(iris)

	var pupil: MeshInstance3D = MeshInstance3D.new()
	var pc: CylinderMesh = CylinderMesh.new()
	pc.top_radius = 0.10
	pc.bottom_radius = 0.10
	pc.height = 0.09
	pupil.mesh = pc
	pupil.material_override = mat_pupil
	pupil.position = Vector3(0.0, 0.78, -0.39)
	pupil.rotation_degrees.x = 90.0
	_visual_root.add_child(pupil)

	# Orbiting golden temple halo
	_ring_mesh = MeshInstance3D.new()
	var tor: TorusMesh = TorusMesh.new()
	tor.inner_radius = 0.50
	tor.outer_radius = 0.58
	_ring_mesh.mesh = tor
	_ring_mesh.material_override = mat_ring
	_ring_mesh.position = Vector3(0.0, 0.78, 0.0)
	_visual_root.add_child(_ring_mesh)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.60, 0.0)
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
	hit_col.position = Vector3(0.0, 0.72, -0.45)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
