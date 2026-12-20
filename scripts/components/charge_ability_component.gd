class_name ChargeAbilityComponent
extends Node
## Reusable multi-charge & cooldown refund tracker (e.g., 2-charge Phase Charge, ability cooldowns).

signal charges_changed(current: int, maximum: int)
signal charge_restored(current: int, maximum: int)
signal ability_used(remaining_charges: int)

@export var ability_name: StringName = &"ability"
@export var max_charges: int = 2
@export var recharge_time: float = 2.5

var current_charges: int = 2
var recharge_elapsed: float = 0.0


func _ready() -> void:
	current_charges = max_charges


func _physics_process(delta: float) -> void:
	tick(delta)


func configure(p_name: StringName, p_max_charges: int, p_recharge_time: float) -> void:
	ability_name = p_name
	max_charges = maxi(1, p_max_charges)
	recharge_time = maxf(0.05, p_recharge_time)
	current_charges = max_charges
	recharge_elapsed = 0.0
	charges_changed.emit(current_charges, max_charges)


func tick(delta: float) -> void:
	if delta <= 0.0 or current_charges >= max_charges:
		return

	recharge_elapsed += delta
	while recharge_elapsed >= recharge_time and current_charges < max_charges:
		recharge_elapsed -= recharge_time
		current_charges += 1
		charge_restored.emit(current_charges, max_charges)
		charges_changed.emit(current_charges, max_charges)

	if current_charges >= max_charges:
		recharge_elapsed = 0.0


func can_use() -> bool:
	return current_charges > 0


func consume() -> bool:
	if not can_use():
		return false
	current_charges -= 1
	ability_used.emit(current_charges)
	charges_changed.emit(current_charges, max_charges)
	return true


func refund_cooldown(seconds: float) -> void:
	if seconds <= 0.0 or current_charges >= max_charges:
		return
	tick(seconds)


func grant_charge(count: int = 1) -> void:
	if count <= 0:
		return
	current_charges = mini(max_charges, current_charges + count)
	if current_charges >= max_charges:
		recharge_elapsed = 0.0
	charges_changed.emit(current_charges, max_charges)


func reset_full() -> void:
	current_charges = max_charges
	recharge_elapsed = 0.0
	charges_changed.emit(current_charges, max_charges)


func get_cooldown_remaining() -> float:
	if current_charges >= max_charges:
		return 0.0
	return maxf(0.0, recharge_time - recharge_elapsed)


func get_recharge_ratio() -> float:
	if current_charges >= max_charges:
		return 1.0
	return clampf(recharge_elapsed / recharge_time, 0.0, 1.0)
