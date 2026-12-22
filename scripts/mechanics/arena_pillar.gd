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


const TEX_PILLAR := preload("res://assets/env/arena_pillar.png")
const TEX_PILLAR_BROKEN := preload("res://assets/env/arena_pillar_broken.png")
var _lit_intact: Texture2D = null
var _lit_broken: Texture2D = null


func _draw() -> void:
	if _lit_intact == null:
		_lit_intact = NormalMapUtil.wrap_lit_texture(TEX_PILLAR, "res://assets/normals/arena_pillar_n.png", 0.56)
		_lit_broken = NormalMapUtil.wrap_lit_texture(TEX_PILLAR_BROKEN, "res://assets/normals/arena_pillar_broken_n.png", 0.45)
	var w := pillar_size.x
	var h := pillar_size.y
	var draw_w := 78.0
	var draw_h := 168.0
	var tex_rect := Rect2(-draw_w * 0.5, -draw_h + 4.0, draw_w, draw_h)

	if is_intact:
		draw_texture_rect(_lit_intact, tex_rect, false)
		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(-46.0, -draw_h - 6.0), "引撞立柱", HORIZONTAL_ALIGNMENT_CENTER, 92.0, 11.5, Color(1.0, 0.90, 0.48))
	else:
		draw_texture_rect(_lit_broken, tex_rect, false)
		var ratio := clampf(respawn_elapsed / maxf(0.1, respawn_duration), 0.0, 1.0)
		draw_rect(Rect2(-w * 0.6, -12.0, w * 1.2, 6.0), Color(0.06, 0.08, 0.14, 0.85))
		draw_rect(Rect2(-w * 0.6, -12.0, w * 1.2 * ratio, 6.0), Color(0.38, 0.84, 1.0, 0.9))

	if _shatter_fx_timer > 0.0:
		var t := 1.0 - (_shatter_fx_timer / 0.45)
		var r := lerpf(16.0, 115.0, t)
		var a := clampf(1.0 - t, 0.0, 1.0)
		draw_arc(Vector2(0.0, -h * 0.5), r, 0.0, TAU, 32, Color(1.0, 0.9, 0.38, a), 4.5)
