class_name Hurtbox3D
extends Area3D

signal hurt(damage: int, knockback: Vector3)


func receive_hit(damage: int, knockback: Vector3) -> void:
	if damage <= 0:
		return
	hurt.emit(damage, knockback)
