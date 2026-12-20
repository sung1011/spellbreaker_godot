class_name FloatingText
extends Node2D
## Elastic pop-in combat floating text with crisp 4-way dark outline for readability over bright additive VFX.

var text: String = ""
var color: Color = Color.WHITE
var scale_mult: float = 1.0
var duration: float = 0.88

var _elapsed: float = 0.0
var _vel: Vector2 = Vector2(0.0, -78.0)


func setup(p_pos: Vector2, p_text: String, p_color: Color, p_scale: float = 1.0) -> void:
	global_position = p_pos
	text = p_text
	color = p_color
	scale_mult = p_scale
	z_index = 48
	var is_big := p_scale >= 1.2
	duration = 1.02 if is_big else 0.82
	_vel = Vector2(randf_range(-24.0, 24.0), -92.0 * clampf(p_scale, 0.9, 1.3))


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	global_position += _vel * delta
	_vel.x = move_toward(_vel.x, 0.0, 52.0 * delta)
	_vel.y = move_toward(_vel.y, -8.0, 155.0 * delta)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var t := clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	# Elastic overshoot pop-in (0.45 -> 1.32 -> 1.0) in first 18% of lifetime
	var pop := 1.0
	if t < 0.09:
		pop = lerpf(0.48, 1.34, t / 0.09)
	elif t < 0.22:
		pop = lerpf(1.34, 1.0, (t - 0.09) / 0.13)

	var alpha := clampf(1.0 - pow(maxf(0.0, (t - 0.25) / 0.75), 2.0), 0.0, 1.0)
	var font_size := int(roundf(15.5 * scale_mult * pop))
	var outline := Color(0.02, 0.03, 0.07, alpha * 0.94)
	var main := Color(color.r, color.g, color.b, alpha)
	# Crisp 4-direction dark stroke makes damage numbers razor-sharp over additive bloom
	for off: Vector2 in [Vector2(-1.6, 0.0), Vector2(1.6, 0.0), Vector2(0.0, -1.6), Vector2(0.0, 1.6), Vector2(1.5, 2.0)]:
		draw_string(font, Vector2(-230.0, 0.0) + off, text, HORIZONTAL_ALIGNMENT_CENTER, 460.0, font_size, outline)
	draw_string(font, Vector2(-230.0, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, 460.0, font_size, main)
