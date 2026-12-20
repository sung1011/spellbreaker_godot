class_name HurtboxComponent
extends Area2D

signal hit_received(attack: CombatAttack)

@export var invulnerable: bool = false


func receive_hit(attack: CombatAttack) -> bool:
	if invulnerable or attack == null:
		return false
	hit_received.emit(attack)
	return true
