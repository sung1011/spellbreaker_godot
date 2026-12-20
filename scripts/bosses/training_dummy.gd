class_name TrainingDummy
extends EnemyBase
## Immortal MMO Training Dummy for practicing 3-tier cast bars (Cyan-Gold / Purple Channel / Red),
## Last-Second Kicks, Stun DR, and testing all 3 Talent Builds without dying.

@export var dummy_tier: SpellData.CastTier = SpellData.CastTier.INTERRUPTIBLE
@export var spell_title: String = "奥术练习弹"
@export var spell_duration: float = 2.4
@export var is_channel_dummy: bool = false

var _practice_spell: SpellData
var _recast_timer: float = 0.7


func _init() -> void:
	display_name = "训练木桩"
	max_hp = 9999.0
	max_stagger = 100.0
	uses_stagger_bar = true
	immune_to_hard_stun = false
	is_main_boss = false
	body_size = Vector2(44.0, 62.0)


func configure_dummy(p_name: String, p_tier: SpellData.CastTier, p_spell_title: String, p_duration: float = 2.4, p_channel: bool = false) -> void:
	display_name = p_name
	dummy_tier = p_tier
	spell_title = p_spell_title
	spell_duration = p_duration
	is_channel_dummy = p_channel


func _on_enemy_ready() -> void:
	var is_int := (dummy_tier == SpellData.CastTier.INTERRUPTIBLE)
	var req_stun := (dummy_tier == SpellData.CastTier.STUNNABLE_ONLY)
	_practice_spell = SpellData.create(
		&"dummy_cast",
		spell_title,
		spell_duration,
		is_int,
		0.0,
		35.0 if (is_int or req_stun) else 0.0,
		req_stun,
		is_channel_dummy
	)
	# Auto-heal whenever HP drops below 20% so players can test infinite DPS rotations
	health.health_changed.connect(func(cur: float, mx: float) -> void:
		if cur > 0.0 and cur < mx * 0.20:
			health.reset_full(mx)
	)


func _physics_process(delta: float) -> void:
	_tick_base_visuals(delta)
	velocity.y = minf(800.0, velocity.y + 1450.0 * delta)
	velocity.x = 0.0

	if not is_incapacitated() and not cast_bar.is_casting:
		_recast_timer -= delta
		if _recast_timer <= 0.0:
			cast_bar.start_cast(_practice_spell)
			_recast_timer = 1.4

	move_and_slide()
	queue_redraw()


func _on_cast_completed(_spell: SpellData) -> void:
	CombatFeel.spawn_text(global_position + Vector2(0.0, -56.0), "读条完成 (练习)", Color(0.75, 0.82, 0.94), 0.95)
	_recast_timer = 1.35


func _on_interrupted_penalty(_spell: SpellData) -> void:
	_recast_timer = 1.65


func _on_died() -> void:
	# Never destroy training dummy; instantly reset full HP
	health.reset_full(health.max_hp)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -56.0), "木桩血量重置", Color(0.5, 0.9, 1.0), 1.0)


func _draw() -> void:
	var accent := Color(0.24, 0.88, 1.0)
	if dummy_tier == SpellData.CastTier.STUNNABLE_ONLY:
		accent = Color(0.76, 0.36, 1.0)
	elif dummy_tier == SpellData.CastTier.UNINTERRUPTIBLE:
		accent = Color(1.0, 0.28, 0.38)

	var fill := Color(0.16, 0.20, 0.30)
	if stagger.is_staggered:
		fill = Color(0.48, 0.42, 0.26)
	elif status.is_stunned():
		fill = Color(0.34, 0.20, 0.48)
	if _hit_flash_timer > 0.0:
		fill = Color.WHITE

	var half := body_size * 0.5
	var rect := Rect2(-half.x, -half.y, body_size.x, body_size.y)
	draw_rect(rect, fill)
	draw_rect(rect, accent, false, 2.5)

	# Crosshair target emblem on dummy chest
	draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 24, accent, 2.0)
	draw_line(Vector2(-16.0, 0.0), Vector2(16.0, 0.0), accent, 1.5)
	draw_line(Vector2(0.0, -16.0), Vector2(0.0, 16.0), accent, 1.5)

	var font := ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(-70.0, half.y + 16.0), display_name, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 11.5, accent)

	_draw_status_overlays()
