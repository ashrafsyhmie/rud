class_name IceKnight
extends AngryCarrot

## Frozen Kingdom heavily armored glacial sentinel (`docs/WORLD_DESIGN.md`: Ice Knight).
## Reduces incoming sword damage by 8 flat armor and rewards +60 XP!

var _armor_meshes: Array[MeshInstance3D] = []
var _mat_ice_armor: StandardMaterial3D


func _ready() -> void:
	max_hp = 75
	contact_damage = 20
	xp_reward = 60
	armor_reduction = 8
	patrol_radius = 2.6
	aggro_range = 7.8
	attack_range = 2.7
	chase_speed = 3.2
	lunge_speed = 7.8
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return
	if _flash_timer > 0.0:
		_set_armor_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_armor_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_armor_override(_mat_ice_armor)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.55
	cap.height = 1.60
	col.shape = cap
	col.position = Vector3(0.0, 0.80, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_ice_armor = StandardMaterial3D.new()
	_mat_ice_armor.albedo_color = Color("#5BA8FF")
	_mat_ice_armor.roughness = 0.28
	_mat_ice_armor.metallic = 0.30

	var mat_crystal: StandardMaterial3D = StandardMaterial3D.new()
	mat_crystal.albedo_color = Color("#CFF6FF")
	mat_crystal.emission_enabled = true
	mat_crystal.emission = Color("#5DD4D6") * 0.55

	var mat_visor: StandardMaterial3D = StandardMaterial3D.new()
	mat_visor.albedo_color = Color("#F7C25A")
	mat_visor.emission_enabled = true
	mat_visor.emission = Color("#F7C25A") * 0.85

	_mat_orange = _mat_ice_armor
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	# Glacial breastplate & horned helm
	var torso: MeshInstance3D = MeshInstance3D.new()
	var tb: BoxMesh = BoxMesh.new()
	tb.size = Vector3(0.94, 0.98, 0.72)
	torso.mesh = tb
	torso.material_override = _mat_ice_armor
	torso.position = Vector3(0.0, 0.68, 0.0)
	_visual_root.add_child(torso)
	_armor_meshes.append(torso)

	var helm: MeshInstance3D = MeshInstance3D.new()
	var hb: BoxMesh = BoxMesh.new()
	hb.size = Vector3(0.68, 0.56, 0.64)
	helm.mesh = hb
	helm.material_override = _mat_ice_armor
	helm.position = Vector3(0.0, 1.46, 0.0)
	_visual_root.add_child(helm)
	_armor_meshes.append(helm)

	var visor: MeshInstance3D = MeshInstance3D.new()
	var vb: BoxMesh = BoxMesh.new()
	vb.size = Vector3(0.50, 0.13, 0.08)
	visor.mesh = vb
	visor.material_override = mat_visor
	visor.position = Vector3(0.0, 1.48, -0.33)
	_visual_root.add_child(visor)

	# Ice horns on helm
	for side: float in [-1.0, 1.0]:
		var horn: MeshInstance3D = MeshInstance3D.new()
		var hp: PrismMesh = PrismMesh.new()
		hp.size = Vector3(0.18, 0.38, 0.18)
		horn.mesh = hp
		horn.material_override = mat_crystal
		horn.position = Vector3(side * 0.36, 1.82, 0.0)
		horn.rotation_degrees.z = -side * 22.0
		_visual_root.add_child(horn)

	# Left-arm Tower Ice Shield & Right-arm Frost Blade
	var shield: MeshInstance3D = MeshInstance3D.new()
	var sb: BoxMesh = BoxMesh.new()
	sb.size = Vector3(0.18, 0.96, 0.68)
	shield.mesh = sb
	shield.material_override = mat_crystal
	shield.position = Vector3(-0.62, 0.78, -0.22)
	_visual_root.add_child(shield)

	var blade: MeshInstance3D = MeshInstance3D.new()
	var bb: BoxMesh = BoxMesh.new()
	bb.size = Vector3(0.14, 0.88, 0.20)
	blade.mesh = bb
	blade.material_override = mat_crystal
	blade.position = Vector3(0.60, 0.92, -0.36)
	blade.rotation_degrees.x = -32.0
	_visual_root.add_child(blade)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.80, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 9.0
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.76
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.75, -0.36)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_armor_override(mat: Material) -> void:
	for mi: MeshInstance3D in _armor_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
