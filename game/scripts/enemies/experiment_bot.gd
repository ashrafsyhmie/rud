class_name ExperimentBot
extends AngryCarrot

## Mad Laboratory heavy steel-armored helper bot (`docs/WORLD_DESIGN.md`: Experiment Bot).
## Reduces incoming sword damage by 7 flat armor and rewards +55 XP.

var _chassis_meshes: Array[MeshInstance3D] = []
var _mat_steel: StandardMaterial3D


func _ready() -> void:
	max_hp = 70
	contact_damage = 19
	xp_reward = 55
	armor_reduction = 7
	patrol_radius = 2.6
	aggro_range = 7.6
	attack_range = 2.6
	chase_speed = 3.2
	lunge_speed = 7.6
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return
	if _flash_timer > 0.0:
		_set_bot_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_bot_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_bot_override(_mat_steel)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.54
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.78, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_steel = StandardMaterial3D.new()
	_mat_steel.albedo_color = Color("#697D8E")
	_mat_steel.roughness = 0.45
	_mat_steel.metallic = 0.35

	var mat_visor: StandardMaterial3D = StandardMaterial3D.new()
	mat_visor.albedo_color = Color("#5DD4D6")
	mat_visor.emission_enabled = true
	mat_visor.emission = Color("#5DD4D6") * 0.90

	var mat_bulb: StandardMaterial3D = StandardMaterial3D.new()
	mat_bulb.albedo_color = Color("#F7C25A")
	mat_bulb.emission_enabled = true
	mat_bulb.emission = Color("#EF8D3A") * 0.80

	_mat_orange = _mat_steel
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#FF6B6B") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Boxy retro-cartoon robot chassis & head
	var torso: MeshInstance3D = MeshInstance3D.new()
	var tb: BoxMesh = BoxMesh.new()
	tb.size = Vector3(0.96, 0.92, 0.74)
	torso.mesh = tb
	torso.material_override = _mat_steel
	torso.position = Vector3(0.0, 0.66, 0.0)
	_visual_root.add_child(torso)
	_chassis_meshes.append(torso)

	var head: MeshInstance3D = MeshInstance3D.new()
	var hb: BoxMesh = BoxMesh.new()
	hb.size = Vector3(0.72, 0.52, 0.62)
	head.mesh = hb
	head.material_override = _mat_steel
	head.position = Vector3(0.0, 1.42, 0.0)
	_visual_root.add_child(head)
	_chassis_meshes.append(head)

	# Glowing cyan visor & antenna bulb
	var visor: MeshInstance3D = MeshInstance3D.new()
	var vb: BoxMesh = BoxMesh.new()
	vb.size = Vector3(0.56, 0.16, 0.08)
	visor.mesh = vb
	visor.material_override = mat_visor
	visor.position = Vector3(0.0, 1.44, -0.32)
	_visual_root.add_child(visor)

	var ant: MeshInstance3D = MeshInstance3D.new()
	var ac: CylinderMesh = CylinderMesh.new()
	ac.top_radius = 0.04
	ac.bottom_radius = 0.04
	ac.height = 0.34
	ant.mesh = ac
	ant.material_override = _mat_steel
	ant.position = Vector3(0.0, 1.82, 0.0)
	_visual_root.add_child(ant)

	var bulb: MeshInstance3D = MeshInstance3D.new()
	var bs: SphereMesh = SphereMesh.new()
	bs.radius = 0.11
	bs.height = 0.22
	bulb.mesh = bs
	bulb.material_override = mat_bulb
	bulb.position = Vector3(0.0, 2.02, 0.0)
	_visual_root.add_child(bulb)

	# Clanky robot clamp arms
	for side: float in [-1.0, 1.0]:
		var arm: MeshInstance3D = MeshInstance3D.new()
		var ab: BoxMesh = BoxMesh.new()
		ab.size = Vector3(0.24, 0.58, 0.26)
		arm.mesh = ab
		arm.material_override = _mat_steel
		arm.position = Vector3(side * 0.64, 0.72, -0.10)
		_visual_root.add_child(arm)
		_chassis_meshes.append(arm)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.78, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 8.8
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.74
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.72, -0.35)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_bot_override(mat: Material) -> void:
	for mi: MeshInstance3D in _chassis_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
