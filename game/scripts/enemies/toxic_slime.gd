class_name ToxicSlime
extends AngryCarrot

## Mad Laboratory bouncy lime-ooze blob (`docs/WORLD_DESIGN.md`: Toxic Slime).
## Squishes and bounces across lab tiles with glowing acid-lime gel and floating bubbles.

var _squish_clock: float = 0.0
var _blob_mesh: MeshInstance3D
var _mat_slime: StandardMaterial3D


func _ready() -> void:
	max_hp = 38
	contact_damage = 13
	xp_reward = 35
	patrol_radius = 3.4
	aggro_range = 8.0
	attack_range = 2.7
	chase_speed = 3.8
	lunge_speed = 8.8
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return

	_squish_clock += delta * (8.5 if state == State.CHASE else 4.2)
	var b: float = absf(sin(_squish_clock))
	_visual_root.position.y = b * 0.28 if ai_enabled else 0.0
	var sy: float = 0.85 + b * 0.30
	_visual_root.scale = Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy))

	if _flash_timer > 0.0:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_hit
	elif state == State.TELEGRAPH:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_telegraph
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		if is_instance_valid(_blob_mesh):
			_blob_mesh.material_override = _mat_slime


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 0.95
	col.shape = cap
	col.position = Vector3(0.0, 0.48, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_slime = StandardMaterial3D.new()
	_mat_slime.albedo_color = Color("#7CE038")
	_mat_slime.roughness = 0.32
	_mat_slime.emission_enabled = true
	_mat_slime.emission = Color("#58C424") * 0.35

	var mat_bubble: StandardMaterial3D = StandardMaterial3D.new()
	mat_bubble.albedo_color = Color("#C4FF8A")
	mat_bubble.emission_enabled = true
	mat_bubble.emission = Color("#7CE038") * 0.45

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#2E1F14")

	_mat_orange = _mat_slime
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#F7C25A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	_blob_mesh = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.48
	sph.height = 0.78
	_blob_mesh.mesh = sph
	_blob_mesh.material_override = _mat_slime
	_blob_mesh.position = Vector3(0.0, 0.38, 0.0)
	_visual_root.add_child(_blob_mesh)

	for off: Vector3 in [Vector3(0.24, 0.76, 0.12), Vector3(-0.26, 0.68, -0.06)]:
		var bub: MeshInstance3D = MeshInstance3D.new()
		var bs: SphereMesh = SphereMesh.new()
		bs.radius = 0.11
		bs.height = 0.22
		bub.mesh = bs
		bub.material_override = mat_bubble
		bub.position = off
		_visual_root.add_child(bub)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.08
		es.height = 0.16
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.16, 0.46, -0.42)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.48, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 6.6
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.66
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.44, -0.25)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)
