class_name StaggerComponent
extends Node

signal stagger_changed(current_stagger: float, max_stagger: float)
signal stagger_broken(duration: float)
signal stagger_recovered()

@export var enabled: bool = true
@export var max_stagger: float = 100.0
@export var stagger_duration: float = 3.0
@export var regen_delay: float = 6.0
@export var regen_per_sec: float = 6.0

var current_stagger: float = 100.0
var is_staggered: bool = false
var _stagger_timer: float = 0.0
var _time_since_hit: float = 0.0


func _ready() -> void:
	current_stagger = max_stagger


func reset_full(new_max: float = -1.0) -> void:
	if new_max > 0.0:
		max_stagger = new_max
	current_stagger = max_stagger
	is_staggered = false
	_stagger_timer = 0.0
	_time_since_hit = 0.0
	stagger_changed.emit(current_stagger, max_stagger)


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	if is_staggered:
		_stagger_timer -= delta
		if _stagger_timer <= 0.0:
			is_staggered = false
			current_stagger = max_stagger
			stagger_changed.emit(current_stagger, max_stagger)
			stagger_recovered.emit()
	else:
		_time_since_hit += delta
		if _time_since_hit >= regen_delay and current_stagger < max_stagger:
			current_stagger = minf(max_stagger, current_stagger + regen_per_sec * delta)
			stagger_changed.emit(current_stagger, max_stagger)


func apply_stagger_damage(amount: float) -> bool:
	if not enabled or is_staggered or amount <= 0.0:
		return false
	_time_since_hit = 0.0
	current_stagger = maxf(0.0, current_stagger - amount)
	stagger_changed.emit(current_stagger, max_stagger)
	if current_stagger <= 0.0:
		is_staggered = true
		_stagger_timer = stagger_duration
		stagger_broken.emit(stagger_duration)
		return true
	return false


func get_ratio() -> float:
	return current_stagger / maxf(1.0, max_stagger)
