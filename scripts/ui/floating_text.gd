class_name FloatingText
extends Node2D

var text: String = ""
var color: Color = Color.WHITE
var scale_mult: float = 1.0
var duration: float = 0.85

var _elapsed: float = 0.0
var _vel: Vector2 = Vector2(0.0, -58.0)


func setup(p_pos: Vector2, p_text: String, p_color: Color, p_scale: float = 1.0) -> void:
	global_position = p_pos
	text = p_text
	color = p_color
	scale_mult = p_scale
	_vel = Vector2(randf_range(-14.0, 14.0), -62.0 * clampf(p_scale, 0.85, 1.35))


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	global_position += _vel * delta
	_vel.y = move_toward(_vel.y, -10.0, 95.0 * delta)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var t := _elapsed / duration
	var alpha := clampf(1.0 - pow(t, 2.2), 0.0, 1.0)
	var font_size := int(roundf(15.0 * scale_mult))
	var shadow := Color(0.03, 0.04, 0.08, alpha * 0.9)
	var main := Color(color.r, color.g, color.b, alpha)
	draw_string(font, Vector2(-230.0 + 1.5, 1.5), text, HORIZONTAL_ALIGNMENT_CENTER, 460.0, font_size, shadow)
	draw_string(font, Vector2(-230.0, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, 460.0, font_size, main)
