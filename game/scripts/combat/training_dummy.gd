class_name TrainingDummy
extends StaticBody3D

## Interactive wooden target dummy for testing weapon swings, range, cooldown,
## and Big Bonk (+25%..+150%) upgrade scaling in the Nature Test Scene.

var _post_pivot: Node3D
var _label: Label3D
var _total_damage: int = 0
var _wobble_timer: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build_dummy()


func _process(delta: float) -> void:
	if _wobble_timer > 0.0:
		_wobble_timer = maxf(0.0, _wobble_timer - delta)
		var angle: float = sin(_wobble_timer * 32.0) * 18.0 * (_wobble_timer / 0.45)
		_post_pivot.rotation_degrees.x = angle
		if _wobble_timer <= 0.0:
			_post_pivot.rotation_degrees = Vector3.ZERO


func _on_hurt(damage: int, _knockback: Vector3) -> void:
	_total_damage += damage
	_wobble_timer = 0.45
	_label.text = "Training Dummy\nBONK! -%d DMG (Total: %d)" % [damage, _total_damage]


func _build_dummy() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl_shape: CylinderShape3D = CylinderShape3D.new()
	cyl_shape.radius = 0.36
	cyl_shape.height = 1.45
	col.shape = cyl_shape
	col.position = Vector3(0.0, 0.72, 0.0)
	add_child(col)

	_post_pivot = Node3D.new()
	add_child(_post_pivot)

	var mat_wood: StandardMaterial3D = StandardMaterial3D.new()
	mat_wood.albedo_color = Color("#8B6242")
	mat_wood.roughness = 0.88

	var mat_straw: StandardMaterial3D = StandardMaterial3D.new()
	mat_straw.albedo_color = Color("#E9B949")
	mat_straw.roughness = 0.90

	var mat_red: StandardMaterial3D = StandardMaterial3D.new()
	mat_red.albedo_color = Color("#C94A38")

	var post: MeshInstance3D = MeshInstance3D.new()
	var post_cyl: CylinderMesh = CylinderMesh.new()
	post_cyl.top_radius = 0.10
	post_cyl.bottom_radius = 0.12
	post_cyl.height = 1.45
	post.mesh = post_cyl
	post.material_override = mat_wood
	post.position = Vector3(0.0, 0.72, 0.0)
	_post_pivot.add_child(post)

	var torso: MeshInstance3D = MeshInstance3D.new()
	var torso_cyl: CylinderMesh = CylinderMesh.new()
	torso_cyl.top_radius = 0.32
	torso_cyl.bottom_radius = 0.30
	torso_cyl.height = 0.68
	torso.mesh = torso_cyl
	torso.material_override = mat_straw
	torso.position = Vector3(0.0, 0.95, 0.0)
	_post_pivot.add_child(torso)

	var crossbar: MeshInstance3D = MeshInstance3D.new()
	var bar_box: BoxMesh = BoxMesh.new()
	bar_box.size = Vector3(0.95, 0.12, 0.12)
	crossbar.mesh = bar_box
	crossbar.material_override = mat_wood
	crossbar.position = Vector3(0.0, 1.05, 0.0)
	_post_pivot.add_child(crossbar)

	var bullseye: MeshInstance3D = MeshInstance3D.new()
	var bull_cyl: CylinderMesh = CylinderMesh.new()
	bull_cyl.top_radius = 0.16
	bull_cyl.bottom_radius = 0.16
	bull_cyl.height = 0.05
	bullseye.mesh = bull_cyl
	bullseye.material_override = mat_red
	bullseye.rotation_degrees.x = 90.0
	bullseye.position = Vector3(0.0, 0.96, 0.31)
	_post_pivot.add_child(bullseye)

	# Hurtbox on OrdinaryEnemy layer (bit 4) so PlayerRud's sword hits it!
	var hurtbox: Hurtbox3D = Hurtbox3D.new()
	hurtbox.collision_layer = 4
	hurtbox.collision_mask = 0
	var hurt_col: CollisionShape3D = CollisionShape3D.new()
	hurt_col.shape = cyl_shape
	hurt_col.position = Vector3(0.0, 0.72, 0.0)
	hurtbox.add_child(hurt_col)
	hurtbox.hurt.connect(_on_hurt)
	add_child(hurtbox)

	_label = Label3D.new()
	_label.text = "Training Dummy\nSwing Sword [Click / J]"
	_label.font_size = 34
	_label.outline_size = 8
	_label.modulate = Color("#FFF8E6")
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position = Vector3(0.0, 1.85, 0.0)
	add_child(_label)
