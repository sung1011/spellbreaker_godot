extends Node

var _hitstop_end_msec: int = 0
var _hitstop_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _hitstop_active and Time.get_ticks_msec() >= _hitstop_end_msec:
		Engine.time_scale = 1.0
		_hitstop_active = false


func hitstop(duration_sec: float, scale: float = 0.05) -> void:
	var target_end := Time.get_ticks_msec() + int(duration_sec * 1000.0)
	if target_end > _hitstop_end_msec:
		_hitstop_end_msec = target_end
	Engine.time_scale = clampf(scale, 0.01, 1.0)
	_hitstop_active = true


func shake(intensity: float, duration: float = 0.2) -> void:
	GameEvents.camera_shake_requested.emit(intensity, duration)


func spawn_text(world_pos: Vector2, text: String, color: Color = Color.WHITE, scale_mult: float = 1.0) -> void:
	GameEvents.floating_text_requested.emit(world_pos, text, color, scale_mult)
