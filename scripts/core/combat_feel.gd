extends Node

var _hitstop_end_msec: int = 0
var _hitstop_active: bool = false
var _slowmo_end_msec: int = 0
var _slowmo_active: bool = false
var _slowmo_scale: float = 1.0

var interrupt_streak: int = 0
var using_gamepad: bool = false
var web_audio_unlocked: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	web_audio_unlocked = not OS.has_feature("web")


func _input(event: InputEvent) -> void:
	if not web_audio_unlocked:
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed):
			web_audio_unlocked = true
	if event is InputEventJoypadButton and event.pressed:
		_set_using_gamepad(true)
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.35:
		_set_using_gamepad(true)
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		_set_using_gamepad(false)


func _set_using_gamepad(val: bool) -> void:
	if using_gamepad == val:
		return
	using_gamepad = val
	GameEvents.input_device_changed.emit(val)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _hitstop_active and now >= _hitstop_end_msec:
		_hitstop_active = false
	if _slowmo_active and now >= _slowmo_end_msec:
		_slowmo_active = false
		_slowmo_scale = 1.0

	if not _hitstop_active:
		Engine.time_scale = _slowmo_scale if _slowmo_active else 1.0


func hitstop(duration_sec: float, scale: float = 0.05) -> void:
	var target_end := Time.get_ticks_msec() + int(duration_sec * 1000.0)
	if target_end > _hitstop_end_msec:
		_hitstop_end_msec = target_end
	Engine.time_scale = clampf(scale, 0.01, 1.0)
	_hitstop_active = true


func slow_motion(duration_sec: float, scale: float = 0.22) -> void:
	var target_end := Time.get_ticks_msec() + int(duration_sec * 1000.0)
	if target_end > _slowmo_end_msec:
		_slowmo_end_msec = target_end
	_slowmo_scale = clampf(scale, 0.08, 1.0)
	_slowmo_active = true
	if not _hitstop_active:
		Engine.time_scale = _slowmo_scale


func shake(intensity: float, duration: float = 0.2) -> void:
	GameEvents.camera_shake_requested.emit(intensity, duration)


func zoom_punch(zoom_delta: float, duration: float = 0.22) -> void:
	GameEvents.camera_zoom_punch_requested.emit(zoom_delta, duration)


func screen_flash(color: Color, duration: float = 0.24) -> void:
	GameEvents.screen_flash_requested.emit(color, duration)


func camera_kick(kick_vec: Vector2) -> void:
	GameEvents.camera_kick_requested.emit(kick_vec)


func chroma_pulse(strength: float = 0.012, duration: float = 0.22) -> void:
	GameEvents.chroma_pulse_requested.emit(strength, duration)


func impact_frame(color: Color = Color(1.0, 0.94, 0.45), duration: float = 0.075) -> void:
	GameEvents.impact_frame_requested.emit(color, duration)


func register_interrupt(_is_last_second: bool = false) -> int:
	interrupt_streak += 1
	return interrupt_streak


func reset_interrupt_streak() -> void:
	interrupt_streak = 0


func get_interrupt_pitch_scale() -> float:
	# Smooth ascending pentatonic/semitone staircase per consecutive interrupt (capped at +45%)
	return 1.0 + float(mini(maxi(0, interrupt_streak - 1), 6)) * 0.075


func spawn_text(world_pos: Vector2, text: String, color: Color = Color.WHITE, scale_mult: float = 1.0) -> void:
	GameEvents.floating_text_requested.emit(world_pos, text, color, scale_mult)
