class_name WorldCastBar
extends Node2D

@export var bar_size: Vector2 = Vector2(138.0, 14.0)
@export var is_player_bar: bool = false

var _cast_bar: CastBarComponent = null
var _active_spell: SpellData = null
var _progress: float = 0.0
var _remaining: float = 0.0
var _pulse_time: float = 0.0

var _shatter_timer: float = 0.0
var _shatter_duration: float = 0.55
var _shatter_text: String = "INTERRUPTED!"
var _shatter_color: Color = Color(1.0, 0.85, 0.25)


func bind(cast_bar: CastBarComponent) -> void:
	_cast_bar = cast_bar
	if _cast_bar == null:
		return
	_cast_bar.cast_started.connect(_on_cast_started)
	_cast_bar.cast_progressed.connect(_on_cast_progressed)
	_cast_bar.cast_completed.connect(_on_cast_completed)
	_cast_bar.cast_interrupted.connect(_on_cast_interrupted)
	_cast_bar.cast_cancelled.connect(_on_cast_cancelled)


func _process(delta: float) -> void:
	var needs_redraw := false
	if _active_spell != null:
		_pulse_time += delta * 10.0
		needs_redraw = true
	if _shatter_timer > 0.0:
		_shatter_timer = maxf(0.0, _shatter_timer - delta)
		needs_redraw = true
	if needs_redraw:
		queue_redraw()


func _on_cast_started(spell: SpellData) -> void:
	_active_spell = spell
	_progress = 0.0
	_remaining = spell.cast_time
	_pulse_time = 0.0
	_shatter_timer = 0.0
	queue_redraw()


func _on_cast_progressed(progress: float, elapsed: float, total: float) -> void:
	_progress = progress
	_remaining = maxf(0.0, total - elapsed)
	queue_redraw()


func _on_cast_completed(_spell: SpellData) -> void:
	_active_spell = null
	_progress = 0.0
	queue_redraw()


func _on_cast_interrupted(_spell: SpellData) -> void:
	var is_last_sec := _cast_bar != null and _cast_bar.last_interrupt_was_last_second
	_active_spell = null
	_shatter_timer = _shatter_duration
	_shatter_text = "LAST-SEC INTERRUPT!" if is_last_sec else "INTERRUPTED!"
	_shatter_color = Color(1.0, 0.95, 0.35) if is_last_sec else Color(1.0, 0.86, 0.28)
	queue_redraw()


func _on_cast_cancelled(_spell: SpellData) -> void:
	_active_spell = null
	_shatter_timer = 0.28
	_shatter_text = "CANCELLED"
	_shatter_color = Color(0.75, 0.82, 0.95)
	queue_redraw()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var rect := Rect2(-bar_size.x * 0.5, -bar_size.y * 0.5, bar_size.x, bar_size.y)

	if _shatter_timer > 0.0:
		var t := 1.0 - (_shatter_timer / _shatter_duration)
		var alpha := clampf(1.0 - pow(t, 1.5), 0.0, 1.0)
		var col := Color(_shatter_color.r, _shatter_color.g, _shatter_color.b, alpha)
		# Multi-shard fractured cast bar pieces spinning outward
		for k in range(5):
			var frac := float(k) / 5.0
			var seg_w := rect.size.x * 0.21
			var base_x := rect.position.x + frac * rect.size.x
			var dir_x := (float(k) - 2.0) * 16.0
			var dir_y := -18.0 + absf(float(k) - 2.0) * 8.0 + t * 38.0
			var shard := Rect2(base_x + dir_x * t, rect.position.y + dir_y * t, seg_w * (1.0 - t * 0.3), rect.size.y * (1.0 - t * 0.25))
			draw_rect(shard, col)
			draw_rect(shard, Color(1.0, 1.0, 1.0, alpha * 0.75), false, 1.2)
		if font != null:
			draw_string(font, Vector2(-84.0 + 1.5, -bar_size.y * 0.85 - t * 18.0 + 1.5), _shatter_text, HORIZONTAL_ALIGNMENT_CENTER, 168.0, 12.5, Color(0.02, 0.03, 0.07, alpha * 0.9))
			draw_string(font, Vector2(-84.0, -bar_size.y * 0.85 - t * 18.0), _shatter_text, HORIZONTAL_ALIGNMENT_CENTER, 168.0, 12.5, col)
		return

	if _active_spell == null:
		return

	var bg_col := Color(0.06, 0.08, 0.14, 0.92)
	draw_rect(rect.grow(2.0), bg_col)

	var in_last_sec := _cast_bar != null and _cast_bar.is_in_last_second_window()
	var cb_mode := SaveManager.is_colorblind_palette()
	var base_col := _active_spell.get_display_color(cb_mode)
	var fill_col := base_col
	var border_col := fill_col.lightened(0.25)
	if not is_player_bar and _active_spell.interruptible:
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		fill_col = Color(1.0, 0.96, 0.58) if in_last_sec else (base_col.lerp(Color.WHITE, pulse * 0.3) if cb_mode else Color(0.18, 0.85, 1.0).lerp(Color(1.0, 0.84, 0.25), pulse * 0.55))
		border_col = Color(1.0, 0.95, 0.55, 0.85 + 0.15 * pulse)
	elif not is_player_bar and _active_spell.requires_stun_to_interrupt:
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		fill_col = Color(1.0, 0.92, 0.72) if in_last_sec else base_col.lerp(Color.WHITE, pulse * 0.25)
		border_col = base_col.lightened(0.2)
	elif not is_player_bar and not _active_spell.interruptible and not _active_spell.requires_stun_to_interrupt:
		border_col = base_col.lightened(0.15)

	var fill_rect := Rect2(rect.position, Vector2(rect.size.x * _progress, rect.size.y))
	draw_rect(fill_rect, fill_col)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * _progress, rect.size.y * 0.35)), Color(1.0, 1.0, 1.0, 0.25))

	# Draw 0.35s Last-Second Kick marker on interruptible & stunnable casts
	if not is_player_bar and (_active_spell.interruptible or _active_spell.requires_stun_to_interrupt) and _active_spell.cast_time > _active_spell.last_second_window:
		var marker_frac := clampf(_active_spell.last_second_window / maxf(0.05, _active_spell.cast_time), 0.0, 1.0)
		var marker_ratio := marker_frac if _active_spell.is_channel else (1.0 - marker_frac)
		var mx := rect.position.x + rect.size.x * marker_ratio
		draw_line(Vector2(mx, rect.position.y), Vector2(mx, rect.end.y), Color(1.0, 1.0, 1.0, 0.9), 2.0)

	draw_rect(rect, border_col, false, 2.0)

	# Badge on left side for instant visual recognition
	if not is_player_bar:
		var badge_rect := Rect2(rect.position.x - 24.0, rect.position.y - 2.0, 20.0, rect.size.y + 4.0)
		var badge_bg := base_col if cb_mode else (Color(0.98, 0.78, 0.18) if _active_spell.interruptible else Color(0.85, 0.16, 0.28))
		var badge_txt := "!" if _active_spell.interruptible else "X"
		if _active_spell.requires_stun_to_interrupt:
			badge_bg = base_col if cb_mode else Color(0.7, 0.3, 0.98)
			badge_txt = "S"
		draw_rect(badge_rect, badge_bg)
		if font != null:
			draw_string(font, badge_rect.position + Vector2(6.0, 14.0), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.06, 0.08, 0.12))

	if font != null:
		var title := "%s %.1fs" % [_active_spell.display_name, _remaining]
		var pill_rect := Rect2(rect.position.x - 16.0, rect.position.y - 19.0, rect.size.x + 32.0, 16.0)
		draw_rect(pill_rect, Color(0.03, 0.05, 0.10, 0.82))
		draw_string(
			font,
			Vector2(pill_rect.position.x, rect.position.y - 6.0),
			title,
			HORIZONTAL_ALIGNMENT_CENTER,
			pill_rect.size.x,
			11,
			Color.WHITE
		)
