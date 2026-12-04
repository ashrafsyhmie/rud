class_name ArrowProjectile
extends Area3D

## Ranged arrow fired by RUD's Sprout Bow.
## Masks ONLY Layer 1 (Environment) + Layer 3 (OrdinaryEnemy) so arrows stop on walls,
## damage ordinary enemies, and NEVER damage knowledge bosses (FR-02, FR-04).

signal hit_target(target: Hurtbox3D)

var damage: int = 13
var knockback_strength: float = 5.2
var speed: float = 18.0
var max_distance: float = 12.0
var direction: Vector3 = Vector3.FORWARD

var _traveled: float = 0.0
var _consumed: bool = false


func _ready() -> void:
	# Layer 4 (bit 8) = PlayerWeaponHitbox; masks Layer 1 (Environment=1) + Layer 3 (OrdinaryEnemy=4).
	collision_layer = 8
	collision_mask = 5
	monitoring = true
	monitorable = false

	var col: CollisionShape3D = CollisionShape3D.new()
	var sphere: SphereShape3D = SphereShape3D.new()
	sphere.radius = 0.28
	col.shape = sphere
	add_child(col)

	_build_arrow_visual()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func launch(start_pos: Vector3, aim_dir: Vector3, p_damage: int, p_knockback: float) -> void:
	global_position = start_pos
	var flat_dir: Vector3 = Vector3(aim_dir.x, 0.0, aim_dir.z)
	direction = flat_dir.normalized() if flat_dir.length_squared() > 0.0001 else Vector3.FORWARD
	damage = maxi(1, p_damage)
	knockback_strength = maxf(0.0, p_knockback)
	if is_inside_tree():
		look_at(global_position + direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	var step: float = speed * delta
	global_position += direction * step
	_traveled += step
	if _traveled >= max_distance:
		_consume()


func _on_area_entered(area: Area3D) -> void:
	if _consumed:
		return
	if not (area is Hurtbox3D):
		return
	var hurtbox: Hurtbox3D = area as Hurtbox3D
	_consumed = true
	hurtbox.receive_hit(damage, direction * knockback_strength)
	hit_target.emit(hurtbox)
	queue_free()


func _on_body_entered(_body: Node3D) -> void:
	if _consumed:
		return
	_consume()


func _consume() -> void:
	_consumed = true
	queue_free()


func _build_arrow_visual() -> void:
	var wood_mat: StandardMaterial3D = StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#8B5A2B")
	wood_mat.roughness = 0.8

	var tip_mat: StandardMaterial3D = StandardMaterial3D.new()
	tip_mat.albedo_color = Color("#7BC043")
	tip_mat.emission_enabled = true
	tip_mat.emission = Color("#7BC043") * 0.45

	var feather_mat: StandardMaterial3D = StandardMaterial3D.new()
	feather_mat.albedo_color = Color("#F7C25A")

	var shaft: MeshInstance3D = MeshInstance3D.new()
	var sc: CylinderMesh = CylinderMesh.new()
	sc.top_radius = 0.025
	sc.bottom_radius = 0.025
	sc.height = 0.85
	shaft.mesh = sc
	shaft.material_override = wood_mat
	shaft.rotation_degrees.x = 90.0
	add_child(shaft)

	var tip: MeshInstance3D = MeshInstance3D.new()
	var tc: CylinderMesh = CylinderMesh.new()
	tc.top_radius = 0.0
	tc.bottom_radius = 0.085
	tc.height = 0.22
	tip.mesh = tc
	tip.material_override = tip_mat
	tip.rotation_degrees.x = -90.0
	tip.position = Vector3(0.0, 0.0, -0.50)
	add_child(tip)

	var fletch: MeshInstance3D = MeshInstance3D.new()
	var fb: BoxMesh = BoxMesh.new()
	fb.size = Vector3(0.14, 0.04, 0.18)
	fletch.mesh = fb
	fletch.material_override = feather_mat
	fletch.position = Vector3(0.0, 0.0, 0.36)
	add_child(fletch)
