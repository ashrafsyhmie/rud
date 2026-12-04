class_name TempleSentinel
extends AngryCarrot

## Lost Temple heavy armored guardian knight (`docs/WORLD_DESIGN.md`: Temple Sentinel).
## Wields a glowing sandstone-and-gold rune shield with 6 flat armor reduction and +50 XP reward.

var _armor_meshes: Array[MeshInstance3D] = []
var _mat_sandstone: StandardMaterial3D


func _ready() -> void:
	max_hp = 65
	contact_damage = 18
	xp_reward = 50
	armor_reduction = 6
	patrol_radius = 2.4
	aggro_range = 7.4
	attack_range = 2.5
	chase_speed = 3.0
	lunge_speed = 7.2
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return
	if _flash_timer > 0.0:
		_set_sentinel_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_sentinel_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_sentinel_override(_mat_sandstone)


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

	_mat_sandstone = StandardMaterial3D.new()
	_mat_sandstone.albedo_color = Color("#B58E5B")
	_mat_sandstone.roughness = 0.85

	var mat_gold: StandardMaterial3D = StandardMaterial3D.new()
	mat_gold.albedo_color = Color("#F7C25A")
	mat_gold.roughness = 0.45

	var mat_rune: StandardMaterial3D = StandardMaterial3D.new()
	mat_rune.albedo_color = Color("#5BA8FF")
	mat_rune.emission_enabled = true
	mat_rune.emission = Color("#5BA8FF") * 0.85

	_mat_orange = _mat_sandstone
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#EF8D3A")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#F7C25A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Carved sandstone knight torso + helmet
	var torso: MeshInstance3D = MeshInstance3D.new()
	var tb: BoxMesh = BoxMesh.new()
	tb.size = Vector3(0.95, 1.05, 0.68)
	torso.mesh = tb
	torso.material_override = _mat_sandstone
	torso.position = Vector3(0.0, 0.68, 0.0)
	_visual_root.add_child(torso)
	_armor_meshes.append(torso)

	var helm: MeshInstance3D = MeshInstance3D.new()
	var hb: BoxMesh = BoxMesh.new()
	hb.size = Vector3(0.62, 0.52, 0.56)
	helm.mesh = hb
	helm.material_override = _mat_sandstone
	helm.position = Vector3(0.0, 1.44, 0.0)
	_visual_root.add_child(helm)
	_armor_meshes.append(helm)

	# Golden pharaoh crest & glowing blue visor slit
	var crest: MeshInstance3D = MeshInstance3D.new()
	var cb: BoxMesh = BoxMesh.new()
	cb.size = Vector3(0.18, 0.34, 0.64)
	crest.mesh = cb
	crest.material_override = mat_gold
	crest.position = Vector3(0.0, 1.76, 0.0)
	_visual_root.add_child(crest)

	var visor: MeshInstance3D = MeshInstance3D.new()
	var vb: BoxMesh = BoxMesh.new()
	vb.size = Vector3(0.46, 0.11, 0.08)
	visor.mesh = vb
	visor.material_override = mat_rune
	visor.position = Vector3(0.0, 1.44, -0.29)
	_visual_root.add_child(visor)

	# Front sandstone-and-gold rune shield
	var shield: MeshInstance3D = MeshInstance3D.new()
	var sb: BoxMesh = BoxMesh.new()
	sb.size = Vector3(0.66, 0.88, 0.14)
	shield.mesh = sb
	shield.material_override = mat_gold
	shield.position = Vector3(-0.48, 0.66, -0.34)
	_visual_root.add_child(shield)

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
	_hitbox.knockback_strength = 8.6
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.74
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.72, -0.35)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_sentinel_override(mat: Material) -> void:
	for mi: MeshInstance3D in _armor_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
