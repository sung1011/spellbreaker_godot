class_name CastBarComponent
extends Node

signal cast_started(spell: SpellData)
signal cast_progressed(progress: float, elapsed: float, total: float)
signal channel_tick(spell: SpellData, tick_index: int)
signal cast_completed(spell: SpellData)
signal cast_interrupted(spell: SpellData)
signal cast_interrupt_rejected(spell: SpellData, reason: String)
signal cast_cancelled(spell: SpellData)

@export var speed_scale: float = 1.0

var current_spell: SpellData = null
var elapsed: float = 0.0
var is_casting: bool = false
var last_interrupt_was_last_second: bool = false
var last_interrupt_by_stun: bool = false
var _channel_tick_accum: float = 0.0
var _channel_tick_count: int = 0


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if delta <= 0.0 or not is_casting or current_spell == null:
		return
	var scaled_delta := delta * maxf(0.1, speed_scale)
	elapsed += scaled_delta
	var total := maxf(0.05, current_spell.cast_time)

	if current_spell.is_channel:
		_channel_tick_accum += scaled_delta
		var interval := maxf(0.05, current_spell.channel_tick_interval)
		while _channel_tick_accum >= interval and elapsed <= total + 0.0001:
			_channel_tick_accum -= interval
			_channel_tick_count += 1
			channel_tick.emit(current_spell, _channel_tick_count)

	var progress := get_progress()
	cast_progressed.emit(progress, elapsed, total)
	if elapsed >= total:
		var finished_spell := current_spell
		is_casting = false
		current_spell = null
		elapsed = 0.0
		_channel_tick_accum = 0.0
		_channel_tick_count = 0
		cast_completed.emit(finished_spell)


func start_cast(spell: SpellData) -> void:
	if spell == null:
		return
	current_spell = spell
	elapsed = 0.0
	_channel_tick_accum = 0.0
	_channel_tick_count = 0
	last_interrupt_was_last_second = false
	last_interrupt_by_stun = false
	is_casting = true
	cast_started.emit(spell)


func try_interrupt(by_stun: bool = false) -> bool:
	if not is_casting or current_spell == null:
		return false
	var can_break := false
	var reject_reason := ""
	if current_spell.requires_stun_to_interrupt:
		can_break = by_stun
		if not can_break:
			reject_reason = "requires_stun"
	elif current_spell.interruptible:
		can_break = true
	else:
		reject_reason = "uninterruptible"

	if not can_break:
		cast_interrupt_rejected.emit(current_spell, reject_reason)
		return false

	var broken_spell := current_spell
	last_interrupt_was_last_second = is_in_last_second_window()
	last_interrupt_by_stun = by_stun
	is_casting = false
	current_spell = null
	elapsed = 0.0
	_channel_tick_accum = 0.0
	_channel_tick_count = 0
	cast_interrupted.emit(broken_spell)
	return true


func force_cancel() -> void:
	if not is_casting or current_spell == null:
		return
	var cancelled_spell := current_spell
	is_casting = false
	current_spell = null
	elapsed = 0.0
	_channel_tick_accum = 0.0
	_channel_tick_count = 0
	cast_cancelled.emit(cancelled_spell)


func get_remaining_time() -> float:
	if not is_casting or current_spell == null:
		return 0.0
	return maxf(0.0, maxf(0.05, current_spell.cast_time) - elapsed)


func is_in_last_second_window() -> bool:
	if not is_casting or current_spell == null:
		return false
	if not current_spell.interruptible and not current_spell.requires_stun_to_interrupt:
		return false
	return get_remaining_time() <= current_spell.last_second_window


func get_progress() -> float:
	if not is_casting or current_spell == null:
		return 0.0
	var ratio := clampf(elapsed / maxf(0.05, current_spell.cast_time), 0.0, 1.0)
	return (1.0 - ratio) if current_spell.is_channel else ratio
