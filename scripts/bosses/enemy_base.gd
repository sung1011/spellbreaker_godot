class_name EnemyBase
extends CharacterBody2D

signal defeated(enemy: EnemyBase)

@export var display_name: String = "Enemy"
@export var max_hp: float = 200.0
@export var max_stagger: float = 100.0
@export var uses_stagger_bar: bool = true
@export var immune_to_hard_stun: bool = false
@export var is_main_boss: bool = false
@export var body_size: Vector2 = Vector2(44.0, 62.0)

var health: HealthComponent
var stagger: StaggerComponent
var status: StatusEffectComponent
var cast_bar: CastBarComponent
var hurtbox: HurtboxComponent
var world_cast_bar: WorldCastBar

const ENTITY_SHADER := preload("res://shaders/combat_entity.gdshader")

var _active_telegraphs: Array[TelegraphZone] = []
var _hit_flash_timer: float = 0.0
var _star_angle: float = 0.0
var _player_ref: Node2D = null
var _shader_mat: ShaderMaterial = null


func _ready() -> void:
	add_to_group("enemies")
	# Layer 3 = EnemyBody (4), Mask 1 = World ONLY (ZERO solid collision damage with player)
	collision_layer = 4
	collision_mask = 1

	if ENTITY_SHADER != null:
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = ENTITY_SHADER
		material = _shader_mat

	var body_col := CollisionShape2D.new()
	var body_rect := RectangleShape2D.new()
	body_rect.size = body_size
	body_col.shape = body_rect
	add_child(body_col)

	var diff := CombatStats.get_difficulty_profile()
	var scaled_hp := max_hp * float(diff["hp_mult"])

	health = HealthComponent.new()
	health.name = "HealthComponent"
	health.max_hp = scaled_hp
	health.current_hp = scaled_hp
	add_child(health)
	health.died.connect(_on_died)

	stagger = StaggerComponent.new()
	stagger.name = "StaggerComponent"
	stagger.enabled = uses_stagger_bar
	stagger.max_stagger = max_stagger
	stagger.current_stagger = max_stagger
	add_child(stagger)
	stagger.stagger_broken.connect(_on_stagger_broken)
	stagger.stagger_recovered.connect(_on_stagger_recovered)

	status = StatusEffectComponent.new()
	status.name = "StatusEffectComponent"
	status.immune_to_hard_stun = immune_to_hard_stun
	add_child(status)
	status.stun_started.connect(_on_stun_started)
	status.stun_resisted.connect(_on_stun_resisted)

	cast_bar = CastBarComponent.new()
	cast_bar.name = "CastBarComponent"
	cast_bar.speed_scale = float(diff["cast_speed_mult"])
	add_child(cast_bar)
	cast_bar.cast_started.connect(_on_cast_started)
	cast_bar.cast_completed.connect(_on_base_cast_completed)
	cast_bar.cast_completed.connect(_on_cast_completed)
	cast_bar.cast_interrupted.connect(_on_cast_interrupted)
	cast_bar.cast_interrupt_rejected.connect(_on_cast_interrupt_rejected)

	# Hurtbox: Layer 5 = EnemyHurtbox (16), Mask 0
	hurtbox = HurtboxComponent.new()
	hurtbox.name = "HurtboxComponent"
	hurtbox.collision_layer = 16
	hurtbox.collision_mask = 0
	var hurt_col := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = body_size + Vector2(8.0, 8.0)
	hurt_col.shape = hurt_rect
	hurtbox.add_child(hurt_col)
	add_child(hurtbox)
	hurtbox.hit_received.connect(_on_hit_received)

	world_cast_bar = WorldCastBar.new()
	world_cast_bar.position = Vector2(0.0, -body_size.y * 0.5 - 32.0)
	add_child(world_cast_bar)
	world_cast_bar.bind(cast_bar)

	if is_main_boss:
		GameEvents.boss_registered.emit(self)

	_on_enemy_ready()


func _exit_tree() -> void:
	_cancel_all_telegraphs()
	if is_main_boss:
		GameEvents.boss_unregistered.emit(self)


func _on_enemy_ready() -> void:
	pass


func _get_player() -> Node2D:
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player_ref = players[0] as Node2D
	return _player_ref


func is_incapacitated() -> bool:
	return health.is_dead or status.is_stunned() or stagger.is_staggered


func _register_telegraph(zone: TelegraphZone) -> void:
	_active_telegraphs.append(zone)
	zone.tree_exited.connect(func() -> void: _active_telegraphs.erase(zone))


func _cancel_all_telegraphs() -> void:
	for zone in _active_telegraphs.duplicate():
		if is_instance_valid(zone):
			zone.cancel()
	_active_telegraphs.clear()


func _tick_base_visuals(delta: float) -> void:
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	if status.is_stunned() or stagger.is_staggered:
		_star_angle += delta * 5.0
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("hit_flash", clampf(_hit_flash_timer / 0.08, 0.0, 1.0))
		_shader_mat.set_shader_parameter("stagger_arc", 1.0 if stagger.is_staggered else 0.0)
		if cast_bar != null and cast_bar.is_casting and cast_bar.current_spell != null:
			_shader_mat.set_shader_parameter("cast_glow", clampf(0.35 + cast_bar.get_progress() * 0.65, 0.0, 1.0))
			_shader_mat.set_shader_parameter("cast_color", cast_bar.current_spell.get_display_color(SaveManager.is_colorblind_palette()))
		else:
			_shader_mat.set_shader_parameter("cast_glow", 0.0)


func _on_hit_received(attack: CombatAttack) -> void:
	if health.is_dead:
		return

	_hit_flash_timer = 0.08
	var is_bonus_window := stagger.is_staggered
	var dealt := health.apply_damage(attack.damage)
	if dealt > 0.0:
		if attack.source != null and attack.source.is_in_group("player"):
			GameEvents.player_damage_dealt.emit(dealt, is_bonus_window)
		var num_col := Color(1.0, 0.86, 0.25) if is_bonus_window else Color.WHITE
		var num_scale := 1.25 if is_bonus_window else 0.92
		CombatFeel.spawn_text(
			global_position + Vector2(randf_range(-16.0, 16.0), -body_size.y * 0.55),
			"%d" % int(roundf(dealt)),
			num_col,
			num_scale
		)
		CombatVfx.spawn_hit_sparks(global_position + Vector2(randf_range(-12.0, 12.0), randf_range(-16.0, 12.0)), num_col)
		SfxSynth.play(&"hit", 0.1, -3.0)

	# 1. Check Interrupt first (highest priority dopamine moment)
	var did_interrupt := false
	if (attack.can_interrupt or attack.stun_duration > 0.0) and cast_bar.is_casting:
		did_interrupt = cast_bar.try_interrupt(attack.stun_duration > 0.0)

	# 2. Apply Stagger damage
	if attack.stagger_damage > 0.0 and uses_stagger_bar:
		stagger.apply_stagger_damage(attack.stagger_damage)

	# 3. Apply Hard Stun (with DR on elites; resisted on major bosses who use Stagger bar)
	if attack.stun_duration > 0.0:
		var applied := status.apply_stun(attack.stun_duration)
		if applied > 0.0:
			GameEvents.player_stun_landed.emit(self, applied)
			var label := "STUNNED %.1fs" % applied
			CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.85), label, Color(0.85, 0.65, 1.0), 1.15)
		elif immune_to_hard_stun and uses_stagger_bar and not stagger.is_staggered and not did_interrupt:
			CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.85), "重削韧!", Color(0.75, 0.88, 1.0), 1.0)


func _on_cast_started(spell: SpellData) -> void:
	if spell.interruptible or spell.requires_stun_to_interrupt:
		SfxSynth.play(&"cast_interruptible", 0.04)
	else:
		SfxSynth.play(&"cast_uninterruptible", 0.04)


func _on_base_cast_completed(spell: SpellData) -> void:
	if spell != null and (spell.interruptible or spell.requires_stun_to_interrupt) and not (self is TrainingDummy):
		CombatStats.record_missed_interrupt(display_name, spell.display_name)


func _on_cast_completed(_spell: SpellData) -> void:
	pass


func _on_cast_interrupted(spell: SpellData) -> void:
	_cancel_all_telegraphs()
	var is_last_sec := cast_bar.last_interrupt_was_last_second
	var streak := CombatFeel.register_interrupt(is_last_sec)
	var streak_pitch := CombatFeel.get_interrupt_pitch_scale()
	SfxSynth.play_pitched(&"interrupt", streak_pitch, 0.02, 3.5 if is_last_sec else 3.0)
	if is_last_sec:
		SfxSynth.play_pitched(&"last_second_interrupt", streak_pitch, 0.01, 2.5)
	CombatFeel.hitstop(0.095 if is_last_sec else 0.085, 0.04)
	CombatFeel.shake(12.0 if is_last_sec else 10.5, 0.26)
	CombatFeel.zoom_punch(0.065 if is_last_sec else 0.035, 0.24)
	CombatFeel.screen_flash(Color(1.0, 0.92, 0.35, 0.36) if is_last_sec else Color(0.24, 0.90, 1.0, 0.22), 0.26)
	var streak_tag := (" x%d连断" % streak) if streak >= 2 else ""
	var popup_text := ("压哨打断!!" if is_last_sec else "INTERRUPT!") + streak_tag
	var popup_col := Color(1.0, 0.95, 0.35) if is_last_sec else Color(1.0, 0.88, 0.25)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.9 - 18.0), popup_text, popup_col, 1.65 if is_last_sec else 1.5)
	if uses_stagger_bar and spell.stagger_on_interrupt > 0.0:
		var bonus := 15.0 if is_last_sec else 0.0
		stagger.apply_stagger_damage(spell.stagger_on_interrupt + bonus)
	GameEvents.player_interrupt_succeeded.emit(self, spell.display_name)
	if is_last_sec:
		GameEvents.player_last_second_interrupt.emit(self, spell.display_name)
	_on_interrupted_penalty(spell)


func _on_cast_interrupt_rejected(_spell: SpellData, reason: String) -> void:
	if reason == "requires_stun":
		CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.9 - 14.0), "需击晕打断 (Q/U)!", Color(0.82, 0.45, 1.0), 1.15)
	elif reason == "uninterruptible":
		CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.9 - 14.0), "不可打断!", Color(1.0, 0.32, 0.42), 1.05)


func _on_interrupted_penalty(_spell: SpellData) -> void:
	pass


func _on_stun_started(_duration: float) -> void:
	cast_bar.force_cancel()
	_cancel_all_telegraphs()


func _on_stun_resisted() -> void:
	if not immune_to_hard_stun:
		CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.8), "眩晕递减免疫", Color(0.75, 0.78, 0.86), 0.95)


func _on_stagger_broken(duration: float) -> void:
	cast_bar.force_cancel()
	_cancel_all_telegraphs()
	health.incoming_damage_multiplier = 1.5
	SfxSynth.play(&"stagger_break", 0.02, 3.0)
	CombatFeel.hitstop(0.09, 0.04)
	CombatFeel.shake(11.0, 0.30)
	CombatFeel.zoom_punch(0.05, 0.28)
	CombatFeel.screen_flash(Color(1.0, 0.86, 0.28, 0.28), 0.28)
	CombatVfx.spawn_stagger_break(global_position)
	Input.start_joy_vibration(0, 0.45, 0.75, 0.22)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.95), "破防! 1.5x 易伤 (%.0fs)" % duration, Color(1.0, 0.84, 0.25), 1.35)


func _on_stagger_recovered() -> void:
	health.incoming_damage_multiplier = 1.0


func _on_died() -> void:
	cast_bar.force_cancel()
	_cancel_all_telegraphs()
	if is_main_boss:
		SfxSynth.play(&"boss_finisher", 0.01, 2.5)
		CombatFeel.hitstop(0.11, 0.05)
		CombatFeel.slow_motion(0.42, 0.22)
		CombatFeel.zoom_punch(0.075, 0.45)
		CombatFeel.screen_flash(Color(0.38, 1.0, 0.72, 0.32), 0.38)
		CombatVfx.spawn_stagger_break(global_position)
	else:
		SfxSynth.play(&"boss_defeat", 0.02, 2.0)
		CombatFeel.hitstop(0.08, 0.06)
	CombatFeel.shake(12.0, 0.35)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -40.0), "%s 击败!" % display_name, Color(0.4, 1.0, 0.72), 1.4)
	defeated.emit(self)
	queue_free()


func _draw_status_overlays() -> void:
	# Overhead mini HP & Stagger bar for non-main-boss enemies
	if not is_main_boss:
		var w := maxf(54.0, body_size.x + 14.0)
		var top_y := -body_size.y * 0.5 - 14.0
		draw_rect(Rect2(-w * 0.5, top_y, w, 6.0), Color(0.08, 0.1, 0.16, 0.9))
		draw_rect(Rect2(-w * 0.5, top_y, w * health.get_ratio(), 6.0), Color(0.95, 0.28, 0.38))
		if uses_stagger_bar:
			draw_rect(Rect2(-w * 0.5, top_y + 7.0, w, 3.0), Color(0.12, 0.14, 0.2, 0.9))
			var st_col := Color(1.0, 0.85, 0.25) if stagger.is_staggered else Color(0.92, 0.95, 1.0)
			draw_rect(Rect2(-w * 0.5, top_y + 7.0, w * stagger.get_ratio(), 3.0), st_col)

	# Spinning stun / stagger stars
	if status.is_stunned() or stagger.is_staggered:
		var orbit_center := Vector2(0.0, -body_size.y * 0.5 - 10.0)
		for i in 3:
			var a := _star_angle + i * (TAU / 3.0)
			var p := orbit_center + Vector2(cos(a) * 20.0, sin(a) * 6.0)
			draw_circle(p, 4.0, Color(1.0, 0.88, 0.25))
			draw_circle(p, 2.0, Color.WHITE)
