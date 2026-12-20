class_name CastBarComponent
extends Node

signal cast_started(spell: SpellData)
signal cast_progressed(progress: float, elapsed: float, total: float)
signal cast_completed(spell: SpellData)
signal cast_interrupted(spell: SpellData)
signal cast_cancelled(spell: SpellData)

var current_spell: SpellData = null
var elapsed: float = 0.0
var is_casting: bool = false


func _physics_process(delta: float) -> void:
	if not is_casting or current_spell == null:
		return
	elapsed += delta
	var total := maxf(0.05, current_spell.cast_time)
	var progress := clampf(elapsed / total, 0.0, 1.0)
	cast_progressed.emit(progress, elapsed, total)
	if elapsed >= total:
		var finished_spell := current_spell
		is_casting = false
		current_spell = null
		elapsed = 0.0
		cast_completed.emit(finished_spell)


func start_cast(spell: SpellData) -> void:
	if spell == null:
		return
	current_spell = spell
	elapsed = 0.0
	is_casting = true
	cast_started.emit(spell)


func try_interrupt(by_stun: bool = false) -> bool:
	if not is_casting or current_spell == null:
		return false
	var can_break := false
	if current_spell.requires_stun_to_interrupt:
		can_break = by_stun
	elif current_spell.interruptible:
		can_break = true
	if not can_break:
		return false
	var broken_spell := current_spell
	is_casting = false
	current_spell = null
	elapsed = 0.0
	cast_interrupted.emit(broken_spell)
	return true


func force_cancel() -> void:
	if not is_casting or current_spell == null:
		return
	var cancelled_spell := current_spell
	is_casting = false
	current_spell = null
	elapsed = 0.0
	cast_cancelled.emit(cancelled_spell)


func get_progress() -> float:
	if not is_casting or current_spell == null:
		return 0.0
	return clampf(elapsed / maxf(0.05, current_spell.cast_time), 0.0, 1.0)
