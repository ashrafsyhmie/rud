class_name SwordWeapon
extends Node3D

## Modular player weapon supporting Wooden Sword, Timber Battle Axe, and Sprout Hunter Bow.
## Masks ONLY Layer 3 (OrdinaryEnemy) so ordinary weapons never damage knowledge bosses (FR-04).

signal swung()
signal arrow_fired(projectile: ArrowProjectile)

@export var weapon_data: WeaponData

var override_base_damage: int = -1
var weapon_style_id: String = "wooden_sword"

var _hitbox: Hitbox3D
var _hitbox_shape_node: CollisionShape3D
var _visual_pivot: Node3D
var _arrow_bolt: MeshInstance3D
var _cooldown_timer: float = 0.0
var _swing_timer: float = 0.0
var _is_swinging: bool = false

const ACTIVE_SWING_DURATION: float = 0.22


func _ready() -> void:
	if weapon_data == null:
		weapon_data = WeaponData.new()
	_build_sword_visual_and_hitbox()


func apply_weapon_preset(preset_id: String) -> void:
	weapon_style_id = preset_id
	if weapon_data == null:
		weapon_data = WeaponData.new()
	match preset_id:
		"battle_axe":
			weapon_data.weapon_id = "battle_axe"
			weapon_data.display_name = "Timber Axe"
			weapon_data.base_damage = 22
			weapon_data.cooldown_sec = 0.55
			weapon_data.range_meters = 2.35
			weapon_data.knockback_strength = 9.2
		"hunter_bow":
			weapon_data.weapon_id = "hunter_bow"
			weapon_data.display_name = "Sprout Bow"
			weapon_data.base_damage = 13
			weapon_data.cooldown_sec = 0.34
			weapon_data.range_meters = 4.60
			weapon_data.knockback_strength = 5.2
		_:
			weapon_style_id = "wooden_sword"
			weapon_data.weapon_id = "wooden_sword"
			weapon_data.display_name = "Wooden Sword"
			weapon_data.base_damage = 15
			weapon_data.cooldown_sec = 0.38
			weapon_data.range_meters = 2.10
			weapon_data.knockback_strength = 6.5

	if _visual_pivot != null:
		_rebuild_weapon_meshes()
		_sync_hitbox_shape()


func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
	if _is_swinging:
		_swing_timer += delta
		var t: float = clampf(_swing_timer / ACTIVE_SWING_DURATION, 0.0, 1.0)
		if weapon_style_id == "hunter_bow":
			_visual_pivot.rotation_degrees = Vector3(lerpf(-10.0, 4.0, t), 4.0, 0.0)
			if _arrow_bolt != null:
				_arrow_bolt.visible = true
				_arrow_bolt.position = Vector3(0.0, 0.0, lerpf(-0.45, -4.3, t))
		else:
			_visual_pivot.rotation_degrees.y = lerpf(55.0, -75.0, t)
			_visual_pivot.rotation_degrees.x = lerpf(-15.0, 20.0, sin(t * PI))
		if _swing_timer >= ACTIVE_SWING_DURATION:
			_is_swinging = false
			if _hitbox != null:
				_hitbox.set_active(false)
			if _arrow_bolt != null:
				_arrow_bolt.visible = false
			_visual_pivot.rotation_degrees = Vector3(10.0, 25.0, -10.0)


func try_attack(upgrade_state: UpgradeState) -> bool:
	if _cooldown_timer > 0.0:
		return false
	var raw_base: int = override_base_damage if override_base_damage > 0 else weapon_data.base_damage
	var scaled_damage: int = raw_base
	if upgrade_state != null:
		scaled_damage = upgrade_state.get_scaled_damage(raw_base)

	_cooldown_timer = weapon_data.cooldown_sec
	_swing_timer = 0.0
	_is_swinging = true
	if weapon_style_id == "hunter_bow":
		_fire_bow_arrow(scaled_damage)
	else:
		_hitbox.knockback_strength = weapon_data.knockback_strength
		_hitbox.set_active(true, scaled_damage)
	swung.emit()
	return true


func _fire_bow_arrow(scaled_damage: int) -> void:
	var arrow: ArrowProjectile = ArrowProjectile.new()
	var spawn_parent: Node = get_tree().current_scene if (is_inside_tree() and get_tree().current_scene != null) else get_parent()
	if spawn_parent == null:
		arrow.free()
		return
	spawn_parent.add_child(arrow)
	var forward_dir: Vector3 = -global_transform.basis.z
	var spawn_pos: Vector3 = global_position + forward_dir.normalized() * 0.55 + Vector3(0.0, 0.15, 0.0)
	arrow.launch(spawn_pos, forward_dir, scaled_damage, weapon_data.knockback_strength)
	arrow_fired.emit(arrow)


func play_preview_swing() -> void:
	_swing_timer = 0.0
	_is_swinging = true


func _build_sword_visual_and_hitbox() -> void:
	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	_visual_pivot.rotation_degrees = Vector3(10.0, 25.0, -10.0)
	add_child(_visual_pivot)

	_hitbox = Hitbox3D.new()
	_hitbox.name = "SwordHitbox"
	# Layer 4 (bit value 8) = PlayerWeaponHitbox; masks ONLY Layer 3 (bit value 4) = OrdinaryEnemy.
	_hitbox.collision_layer = 8
	_hitbox.collision_mask = 4
	_hitbox_shape_node = CollisionShape3D.new()
	_hitbox.add_child(_hitbox_shape_node)
	add_child(_hitbox)

	_rebuild_weapon_meshes()
	_sync_hitbox_shape()


func _sync_hitbox_shape() -> void:
	if _hitbox == null or _hitbox_shape_node == null:
		return
	var box_shape: BoxShape3D = BoxShape3D.new()
	var width: float = 1.65 if weapon_style_id == "battle_axe" else (0.95 if weapon_style_id == "hunter_bow" else 1.35)
	box_shape.size = Vector3(width, 1.0, weapon_data.range_meters)
	_hitbox_shape_node.shape = box_shape
	_hitbox.position = Vector3(0.0, 0.1, -weapon_data.range_meters * 0.5)


func _rebuild_weapon_meshes() -> void:
	for child: Node in _visual_pivot.get_children():
		child.queue_free()
	_arrow_bolt = null

	var wood_dark: StandardMaterial3D = StandardMaterial3D.new()
	wood_dark.albedo_color = Color("#654B38")
	wood_dark.roughness = 0.85

	var wood_blade: StandardMaterial3D = StandardMaterial3D.new()
	wood_blade.albedo_color = Color("#D99B52")
	wood_blade.roughness = 0.75

	var steel_mat: StandardMaterial3D = StandardMaterial3D.new()
	steel_mat.albedo_color = Color("#B7C4CF")
	steel_mat.roughness = 0.38
	steel_mat.metallic = 0.45

	var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#F7C25A")
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#EF8D3A") * 0.45

	match weapon_style_id:
		"battle_axe":
			# Long oak haft + double-headed steel & gold cleave blades
			var haft: MeshInstance3D = MeshInstance3D.new()
			var hc: CylinderMesh = CylinderMesh.new()
			hc.top_radius = 0.05
			hc.bottom_radius = 0.05
			hc.height = 1.05
			haft.mesh = hc
			haft.material_override = wood_dark
			haft.rotation_degrees.x = 90.0
			haft.position = Vector3(0.0, 0.0, -0.46)
			_visual_pivot.add_child(haft)

			var collar: MeshInstance3D = MeshInstance3D.new()
			var cb: BoxMesh = BoxMesh.new()
			cb.size = Vector3(0.16, 0.16, 0.22)
			collar.mesh = cb
			collar.material_override = gold_mat
			collar.position = Vector3(0.0, 0.0, -0.82)
			_visual_pivot.add_child(collar)

			for side: float in [-1.0, 1.0]:
				var head: MeshInstance3D = MeshInstance3D.new()
				var hb: BoxMesh = BoxMesh.new()
				hb.size = Vector3(0.32, 0.08, 0.36)
				head.mesh = hb
				head.material_override = steel_mat
				head.position = Vector3(side * 0.22, 0.0, -0.82)
				head.rotation_degrees.y = side * 12.0
				_visual_pivot.add_child(head)
		"hunter_bow":
			# Curved oak bow limbs + taut white bowstring + glowing gold arrow bolt
			var grip: MeshInstance3D = MeshInstance3D.new()
			var gb: BoxMesh = BoxMesh.new()
			gb.size = Vector3(0.09, 0.24, 0.10)
			grip.mesh = gb
			grip.material_override = wood_dark
			grip.position = Vector3(0.0, 0.0, -0.22)
			_visual_pivot.add_child(grip)

			for dir: float in [-1.0, 1.0]:
				var limb: MeshInstance3D = MeshInstance3D.new()
				var lb: BoxMesh = BoxMesh.new()
				lb.size = Vector3(0.07, 0.44, 0.08)
				limb.mesh = lb
				limb.material_override = wood_blade
				limb.position = Vector3(0.0, dir * 0.30, -0.14)
				limb.rotation_degrees.x = dir * 24.0
				_visual_pivot.add_child(limb)

			var bstring: MeshInstance3D = MeshInstance3D.new()
			var sc: CylinderMesh = CylinderMesh.new()
			sc.top_radius = 0.015
			sc.bottom_radius = 0.015
			sc.height = 0.92
			bstring.mesh = sc
			var str_mat: StandardMaterial3D = StandardMaterial3D.new()
			str_mat.albedo_color = Color("#FFF8E6")
			bstring.material_override = str_mat
			bstring.position = Vector3(0.0, 0.0, -0.02)
			_visual_pivot.add_child(bstring)

			_arrow_bolt = MeshInstance3D.new()
			var ab: BoxMesh = BoxMesh.new()
			ab.size = Vector3(0.08, 0.08, 0.72)
			_arrow_bolt.mesh = ab
			_arrow_bolt.material_override = gold_mat
			_arrow_bolt.position = Vector3(0.0, 0.0, -0.45)
			_arrow_bolt.visible = false
			_visual_pivot.add_child(_arrow_bolt)
		_:
			# Classic Wooden Sword
			var handle_mesh: MeshInstance3D = MeshInstance3D.new()
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = 0.045
			cyl.bottom_radius = 0.045
			cyl.height = 0.24
			handle_mesh.mesh = cyl
			handle_mesh.material_override = wood_dark
			handle_mesh.rotation_degrees.x = 90.0
			handle_mesh.position = Vector3(0.0, 0.0, -0.12)
			_visual_pivot.add_child(handle_mesh)

			var guard_mesh: MeshInstance3D = MeshInstance3D.new()
			var guard_box: BoxMesh = BoxMesh.new()
			guard_box.size = Vector3(0.32, 0.08, 0.09)
			guard_mesh.mesh = guard_box
			guard_mesh.material_override = wood_dark
			guard_mesh.position = Vector3(0.0, 0.0, -0.25)
			_visual_pivot.add_child(guard_mesh)

			var blade_mesh: MeshInstance3D = MeshInstance3D.new()
			var blade_box: BoxMesh = BoxMesh.new()
			blade_box.size = Vector3(0.14, 0.05, 0.78)
			blade_mesh.mesh = blade_box
			blade_mesh.material_override = wood_blade
			blade_mesh.position = Vector3(0.0, 0.0, -0.66)
			_visual_pivot.add_child(blade_mesh)
