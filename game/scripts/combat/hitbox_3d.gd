class_name Hitbox3D
extends Area3D

signal landed_hit(target: Hurtbox3D)

var damage: int = 10
var knockback_strength: float = 5.0
var active: bool = false
var _hit_targets_this_swing: Array[Hurtbox3D] = []


func _ready() -> void:
	monitoring = true
	monitorable = false
	area_entered.connect(_on_area_entered)


func set_active(enabled: bool, new_damage: int = -1) -> void:
	active = enabled
	if new_damage >= 0:
		damage = new_damage
	if enabled:
		_hit_targets_this_swing.clear()
		for overlapping: Area3D in get_overlapping_areas():
			_try_damage_area(overlapping)
	else:
		_hit_targets_this_swing.clear()


func _on_area_entered(area: Area3D) -> void:
	if active:
		_try_damage_area(area)


func _try_damage_area(area: Area3D) -> void:
	if not (area is Hurtbox3D):
		return
	var hurtbox: Hurtbox3D = area as Hurtbox3D
	if _hit_targets_this_swing.has(hurtbox):
		return
	_hit_targets_this_swing.append(hurtbox)
	var dir: Vector3 = hurtbox.global_position - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.001:
		dir = -global_transform.basis.z
	var knockback: Vector3 = dir.normalized() * knockback_strength
	hurtbox.receive_hit(damage, knockback)
	landed_hit.emit(hurtbox)
