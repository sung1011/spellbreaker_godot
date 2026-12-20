class_name HurtboxComponent
extends Area2D

signal hit_received(attack: CombatAttack)
signal attack_evaded(attack: CombatAttack)

@export var invulnerable: bool = false


func receive_hit(attack: CombatAttack) -> bool:
	if attack == null:
		return false
	if invulnerable:
		attack_evaded.emit(attack)
		return false
	hit_received.emit(attack)
	return true
