class_name ArenaPillar
extends Node2D
## Destructible / rechargeable Sanctum Pillar for baiting Boss charges into a self-stun crash.

signal pillar_crashed(pillar: ArenaPillar, boss: Node2D)
signal pillar_restored(pillar: ArenaPillar)

@export var pillar_size: Vector2 = Vector2(36.0, 128.0)
@export var respawn_duration: float = 11.0

var is_intact: bool = true
var respawn_elapsed: float = 0.0
var _shatter_fx_timer: float = 0.0


func _ready() -> void:
	add_to_group("arena_pillars")


func _physics_process(delta: float) -> void:
	tick(delta)
	queue_redraw()


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	if _shatter_fx_timer > 0.0:
		_shatter_fx_timer = maxf(0.0, _shatter_fx_timer - delta)
	if not is_intact:
		respawn_elapsed += delta
		if respawn_elapsed >= respawn_duration:
			is_intact = true
			respawn_elapsed = 0.0
			pillar_restored.emit(self)


func overlaps_charge_actor(actor_pos: Vector2, actor_half_width: float = 30.0) -> bool:
	if not is_intact:
		return false
	var dx := absf(actor_pos.x - global_position.x)
	var dy := absf(actor_pos.y - (global_position.y - pillar_size.y * 0.5))
	return dx <= (pillar_size.x * 0.5 + actor_half_width) and dy <= (pillar_size.y * 0.65)


func trigger_crash(boss: Node2D) -> bool:
	if not is_intact:
		return false
	is_intact = false
	respawn_elapsed = 0.0
	_shatter_fx_timer = 0.45
	CombatStats.record_pillar_crash()
	SfxSynth.play(&"stagger_break", 0.02, 3.0)
	CombatFeel.hitstop(0.095, 0.04)
	CombatFeel.shake(13.0, 0.34)
	CombatVfx.spawn_stagger_break(global_position + Vector2(0.0, -pillar_size.y * 0.5))
	Input.start_joy_vibration(0, 0.55, 0.85, 0.26)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -pillar_size.y - 16.0), "立柱撞击! Boss 震晕!", Color(1.0, 0.88, 0.28), 1.45)
	pillar_crashed.emit(self, boss)
	return true


func reset_intact() -> void:
	is_intact = true
	respawn_elapsed = 0.0
	_shatter_fx_timer = 0.0
	queue_redraw()


func _draw() -> void:
	var w := pillar_size.x
	var h := pillar_size.y
	var rect := Rect2(-w * 0.5, -h, w, h)

	if is_intact:
		# Glowing sanctum obelisk (clear visual target for charge-baiting)
		draw_rect(rect, Color(0.18, 0.24, 0.38, 0.96))
		draw_rect(Rect2(-w * 0.2, -h + 14.0, w * 0.4, h - 28.0), Color(1.0, 0.84, 0.32, 0.35))
		draw_rect(rect, Color(1.0, 0.86, 0.38), false, 2.5)
		draw_line(Vector2(-w * 0.5, -h), Vector2(0.0, -h - 14.0), Color(1.0, 0.9, 0.45), 2.5)
		draw_line(Vector2(w * 0.5, -h), Vector2(0.0, -h - 14.0), Color(1.0, 0.9, 0.45), 2.5)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(-36.0, -h - 20.0), "引撞立柱", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 11, Color(1.0, 0.88, 0.45))
	else:
		# Broken base + recharge gauge
		draw_rect(Rect2(-w * 0.5, -18.0, w, 18.0), Color(0.14, 0.16, 0.24, 0.8))
		draw_rect(rect, Color(0.45, 0.52, 0.65, 0.25), false, 1.5)
		var ratio := clampf(respawn_elapsed / maxf(0.1, respawn_duration), 0.0, 1.0)
		draw_rect(Rect2(-w * 0.5, -8.0, w * ratio, 6.0), Color(0.45, 0.78, 1.0, 0.8))

	if _shatter_fx_timer > 0.0:
		var t := 1.0 - (_shatter_fx_timer / 0.45)
		var r := lerpf(16.0, 110.0, t)
		var a := clampf(1.0 - t, 0.0, 1.0)
		draw_arc(Vector2(0.0, -h * 0.5), r, 0.0, TAU, 32, Color(1.0, 0.9, 0.38, a), 4.0)
