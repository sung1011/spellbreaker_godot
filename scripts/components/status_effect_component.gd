class_name StatusEffectComponent
extends Node

signal stun_started(duration: float)
signal stun_ended()
signal stun_resisted()
signal damage_buff_changed(multiplier: float, remaining: float, total: float)

@export var immune_to_hard_stun: bool = false
@export var dr_reset_window: float = 12.0

var stun_remaining: float = 0.0
var _dr_stacks: int = 0
var _dr_timer: float = 0.0

var damage_buff_multiplier: float = 1.0
var damage_buff_remaining: float = 0.0
var damage_buff_total: float = 0.0


func _physics_process(delta: float) -> void:
	if stun_remaining > 0.0:
		stun_remaining -= delta
		if stun_remaining <= 0.0:
			stun_remaining = 0.0
			stun_ended.emit()

	if _dr_stacks > 0:
		_dr_timer -= delta
		if _dr_timer <= 0.0:
			_dr_stacks = 0

	if damage_buff_remaining > 0.0:
		damage_buff_remaining -= delta
		if damage_buff_remaining <= 0.0:
			damage_buff_remaining = 0.0
			damage_buff_multiplier = 1.0
			damage_buff_total = 0.0
		damage_buff_changed.emit(damage_buff_multiplier, damage_buff_remaining, damage_buff_total)


func is_stunned() -> bool:
	return stun_remaining > 0.0


func apply_stun(base_duration: float) -> float:
	if base_duration <= 0.0:
		return 0.0
	if immune_to_hard_stun:
		stun_resisted.emit()
		return 0.0

	var dr_factor := 1.0
	if _dr_stacks == 1:
		dr_factor = 0.5
	elif _dr_stacks >= 2:
		dr_factor = 0.0

	if dr_factor <= 0.0:
		stun_resisted.emit()
		return 0.0

	var final_duration := base_duration * dr_factor
	_dr_stacks += 1
	_dr_timer = dr_reset_window
	var was_stunned := is_stunned()
	stun_remaining = maxf(stun_remaining, final_duration)
	if not was_stunned:
		stun_started.emit(stun_remaining)
	return final_duration


func apply_damage_buff(multiplier: float, duration: float) -> void:
	damage_buff_multiplier = maxf(damage_buff_multiplier, multiplier)
	damage_buff_total = duration
	damage_buff_remaining = duration
	damage_buff_changed.emit(damage_buff_multiplier, damage_buff_remaining, damage_buff_total)


func reset_all() -> void:
	stun_remaining = 0.0
	_dr_stacks = 0
	_dr_timer = 0.0
	damage_buff_multiplier = 1.0
	damage_buff_remaining = 0.0
	damage_buff_total = 0.0
	damage_buff_changed.emit(1.0, 0.0, 0.0)
