class_name PotatoKnight
extends AngryCarrot

## Chaotic Backyard slow armored spud paladin (`docs/WORLD_DESIGN.md` & `docs/ENEMY_DESIGN.md`: Potato Knight).
## Carries a shiny kitchen pot-lid shield and colander helmet, reducing incoming weapon hits by 4 armor!

var _spud_meshes: Array[MeshInstance3D] = []
var _mat_potato: StandardMaterial3D


func _ready() -> void:
	max_hp = 50
	contact_damage = 14
	xp_reward = 40
	armor_reduction = 4
	patrol_radius = 2.8
	aggro_range = 7.6
	attack_range = 2.6
	chase_speed = 3.1
	lunge_speed = 7.6
	super._ready()


func _physics_process(delta: float) -> void:
	var prev_flash: float = _flash_timer
	var prev_state: int = state
	super._physics_process(delta)

	if state == State.DEFEATED:
		return
	if _flash_timer > 0.0:
		_set_spud_override(_mat_hit)
	elif state == State.TELEGRAPH:
		_set_spud_override(_mat_telegraph)
	elif prev_flash > 0.0 or prev_state == State.TELEGRAPH:
		_set_spud_override(_mat_potato)


func _build_carrot_actor() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.52
	cap.height = 1.35
	col.shape = cap
	col.position = Vector3(0.0, 0.68, 0.0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	_mat_potato = StandardMaterial3D.new()
	_mat_potato.albedo_color = Color("#B8894E")
	_mat_potato.roughness = 0.85

	var mat_tin: StandardMaterial3D = StandardMaterial3D.new()
	mat_tin.albedo_color = Color("#B8C6D4")
	mat_tin.roughness = 0.32
	mat_tin.metallic = 0.45

	var mat_eye: StandardMaterial3D = StandardMaterial3D.new()
	mat_eye.albedo_color = Color("#2B2118")

	_mat_orange = _mat_potato
	_mat_telegraph = StandardMaterial3D.new()
	_mat_telegraph.albedo_color = Color("#FF6B6B")
	_mat_telegraph.emission_enabled = true
	_mat_telegraph.emission = Color("#EF8D3A") * 0.55

	_mat_hit = StandardMaterial3D.new()
	_mat_hit.albedo_color = Color("#FFF8E6")

	_body_mesh = MeshInstance3D.new()
	_body_mesh.visible = false
	_visual_root.add_child(_body_mesh)

	var body: MeshInstance3D = MeshInstance3D.new()
	var bs: SphereMesh = SphereMesh.new()
	bs.radius = 0.54
	bs.height = 1.22
	body.mesh = bs
	body.material_override = _mat_potato
	body.position = Vector3(0.0, 0.64, 0.0)
	_visual_root.add_child(body)
	_spud_meshes.append(body)

	# Upside-down kitchen colander helmet
	var helm: MeshInstance3D = MeshInstance3D.new()
	var hs: SphereMesh = SphereMesh.new()
	hs.radius = 0.48
	hs.height = 0.50
	helm.mesh = hs
	helm.material_override = mat_tin
	helm.position = Vector3(0.0, 1.15, 0.0)
	_visual_root.add_child(helm)

	# Shiny kitchen pot-lid shield on left arm
	var lid: MeshInstance3D = MeshInstance3D.new()
	var lc: CylinderMesh = CylinderMesh.new()
	lc.top_radius = 0.44
	lc.bottom_radius = 0.44
	lc.height = 0.12
	lid.mesh = lc
	lid.material_override = mat_tin
	lid.position = Vector3(-0.56, 0.68, -0.22)
	lid.rotation_degrees.z = 90.0
	_visual_root.add_child(lid)

	for side: float in [-1.0, 1.0]:
		var eye: MeshInstance3D = MeshInstance3D.new()
		var es: SphereMesh = SphereMesh.new()
		es.radius = 0.075
		es.height = 0.15
		eye.mesh = es
		eye.material_override = mat_eye
		eye.position = Vector3(side * 0.16, 0.80, -0.48)
		_visual_root.add_child(eye)

	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cap
	hurt_col.position = Vector3(0.0, 0.68, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurtbox_hurt)
	add_child(hurtbox)

	_hitbox = Hitbox3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.knockback_strength = 8.0
	var hit_col: CollisionShape3D = CollisionShape3D.new()
	var hit_sphere: SphereShape3D = SphereShape3D.new()
	hit_sphere.radius = 0.70
	hit_col.shape = hit_sphere
	hit_col.position = Vector3(0.0, 0.66, -0.32)
	_hitbox.add_child(hit_col)
	add_child(_hitbox)


func _set_spud_override(mat: Material) -> void:
	for mi: MeshInstance3D in _spud_meshes:
		if is_instance_valid(mi):
			mi.material_override = mat
