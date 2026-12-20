class_name HealthComponent
extends Node

signal health_changed(current_hp: float, max_hp: float)
signal damaged(amount: float)
signal healed(amount: float)
signal died()

@export var max_hp: float = 100.0
var current_hp: float = 100.0
var incoming_damage_multiplier: float = 1.0
var is_dead: bool = false


func _ready() -> void:
	current_hp = max_hp


func reset_full(new_max: float = -1.0) -> void:
	if new_max > 0.0:
		max_hp = new_max
	current_hp = max_hp
	is_dead = false
	incoming_damage_multiplier = 1.0
	health_changed.emit(current_hp, max_hp)


func apply_damage(raw_amount: float) -> float:
	if is_dead or raw_amount <= 0.0:
		return 0.0
	var final_damage := raw_amount * incoming_damage_multiplier
	current_hp = maxf(0.0, current_hp - final_damage)
	damaged.emit(final_damage)
	health_changed.emit(current_hp, max_hp)
	if current_hp <= 0.0:
		is_dead = true
		died.emit()
	return final_damage


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var prev := current_hp
	current_hp = minf(max_hp, current_hp + amount)
	var delta := current_hp - prev
	if delta > 0.0:
		healed.emit(delta)
		health_changed.emit(current_hp, max_hp)
	return delta


func get_ratio() -> float:
	return current_hp / maxf(1.0, max_hp)
