class_name MutantBubble
extends AngryCarrot

## Mad Laboratory floating cyan-iridescent bubble (`docs/WORLD_DESIGN.md`: Mutant Bubble).
## Bobs lightly above the lab tiles and darts rapidly in a long-reach pop lunge.

var _bob_clock: float = 0.0
var _bubble_mesh: MeshInstance3D
var _mat_bubble: StandardMaterial3D


func _ready() -> void:
	max_hp = 30
	contact_damage = 12
	xp_reward = 35
	patrol_radius = 4.2
	aggro_range = 9.2
	attack_range = 3.9
	chase_speed = 4.7
	lunge_speed = 10.4
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_bob_clock += delta * 4.5
	_visual_root.position.y = 0.34 + sin(_bob_clock) * 0.18
	var pulse: float = 1.0 + sin(_bob_clock * 1.4) * 0.06
	_visual_root.scale = Vector3(pulse, 1.0 / pulse, pulse)

	if _flash_timer > 0.0:
		if is_instance_valid(_bubble_mesh):
			_bubble_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_bubble_mesh):
			_bubble_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_bubble_mesh):
			_bubble_mesh.material_override = _mat_bubble


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.15
	col.shape = cap
	col.position = Vector3(0.0, 0.58, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_bubble = StandardMaterial3D.new()
	_mat_bubble.albedo_color = Color("#5DD4D6")
	_mat_bubble.roughness = 0.12
	_mat_bubble.emission_enabled = true
	_mat_bubble.emission = Color("#5BA8FF") * 0.45

	var mat_shine: StandardMaterial3D = StandardMaterial3D.new()
	mat_shine.albedo_color = Color("#FFFFFF")
	mat_shine.emission_enabled = true
	mat_shine.emission = Color("#FFFFFF") * 0.65

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#2E1F14")

	_mat_orange = _mat_bubble
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#FF6B6B") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	_bubble_mesh = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.46
	sph.height = 0.92
	_bubble_mesh.mesh = sph
	_bubble_mesh.material_override = _mat_bubble
	_bubble_mesh.position = Vector3(0.0, 0.72, 0.0)
	_visual_root.add_child(_bubble_mesh)

	# Glossy soap-bubble specular highlight & mini satellite bubbles
	var shine: MeshInstance3D = MeshInstance3D.new()
	var sh_s: SphereMesh = SphereMesh.new()
	sh_s.radius = 0.12
	sh_s.height = 0.20
	shine.mesh = sh_s
	shine.material_override = mat_shine
	shine.position = Vector3(0.22, 0.98, -0.26)
	_visual_root.add_child(shine)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.08
		es.height = 0.16
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.16, 0.72, -0.43)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.58, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.5
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.68
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.68, -0.45)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
