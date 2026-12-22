class_name EnemyBase
extends CharacterBody2D

signal defeated(enemy: EnemyBase)

const COMBAT_FX_SHADER := preload("res://assets/shaders/sprite_combat_fx.gdshader")

@export var display_name: String = "Enemy"
@export var max_hp: float = 200.0
@export var max_stagger: float = 100.0
@export var uses_stagger_bar: bool = true
@export var immune_to_hard_stun: bool = false
@export var is_main_boss: bool = false
@export var body_size: Vector2 = Vector2(44.0, 62.0)
@export var sprite_path: String = ""
@export var sprite_scale: Vector2 = Vector2(0.82, 0.82)
@export var sprite_offset: Vector2 = Vector2(0.0, -6.0)
@export var sprite_faces_left: bool = true
@export var is_floating: bool = false
@export var aggro_range: float = 0.0 # 0 = always active (Bosses/Arena), >0 = scrolling stage aggro radius

var health: HealthComponent
var stagger: StaggerComponent
var status: StatusEffectComponent
var cast_bar: CastBarComponent
var hurtbox: HurtboxComponent
var world_cast_bar: WorldCastBar

var _sprite: Sprite2D = null
var _sprite_mat: ShaderMaterial = null
var _visual_facing: int = -1
var _anim_time: float = 0.0
var _active_telegraphs: Array[TelegraphZone] = []
var _hit_flash_timer: float = 0.0
var _hit_recoil_offset: Vector2 = Vector2.ZERO
var _star_angle: float = 0.0
var _player_ref: Node2D = null


func _ready() -> void:
	add_to_group("enemies")
	# Layer 3 = EnemyBody (4), Mask 1 = World ONLY (ZERO solid collision damage with player)
	collision_layer = 4
	collision_mask = 1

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

	_setup_visual_sprite()

	world_cast_bar = WorldCastBar.new()
	var bar_top := _get_visual_top_y()
	world_cast_bar.position = Vector2(0.0, bar_top - (26.0 if is_main_boss else 34.0))
	world_cast_bar.z_index = 25
	add_child(world_cast_bar)
	world_cast_bar.bind(cast_bar)

	if is_main_boss:
		GameEvents.boss_registered.emit(self)

	_on_enemy_ready()


func _get_visual_top_y() -> float:
	if _sprite != null and _sprite.texture != null:
		var drawn_h := float(_sprite.texture.get_height()) * sprite_scale.y
		return minf(-body_size.y * 0.5, sprite_offset.y - drawn_h * 0.46)
	return -body_size.y * 0.5


const TEX_CAST_CIRCLE_3D := preload("res://assets/vfx/vfx_cast_circle_strip.png")
var _cast_light: PointLight2D = null


func _setup_visual_sprite() -> void:
	if sprite_path.is_empty():
		return
	var tex := load(sprite_path) as Texture2D
	if tex == null:
		return
	# Normalize high-res v2.0 painterly sprites (168..288px) into heroic commercial world proportions
	var tex_h := maxf(1.0, float(tex.get_height()))
	var target_h := 168.0 if is_main_boss else clampf(body_size.y * 1.85, 76.0, 148.0)
	if sprite_path.contains("archon_singularity"):
		target_h = 192.0
	elif sprite_path.contains("twin_luna"):
		target_h = 154.0
	var norm_s := target_h / tex_h
	sprite_scale = Vector2(norm_s, norm_s)
	if is_floating:
		sprite_offset = Vector2(0.0, -target_h * 0.16)
	else:
		sprite_offset = Vector2(0.0, body_size.y * 0.5 - target_h * 0.47)

	_sprite = Sprite2D.new()
	_sprite.name = "VisualSprite"
	_sprite.texture = NormalMapUtil.wrap_from_sprite_path(tex, sprite_path, 0.54)
	_sprite.position = sprite_offset
	_sprite.scale = sprite_scale
	_sprite.z_index = 2
	_sprite_mat = ShaderMaterial.new()
	_sprite_mat.shader = COMBAT_FX_SHADER
	_sprite.material = _sprite_mat
	add_child(_sprite)

	# Real-time 2D dynamic light illuminating 3D Normal-Mapped Boss armor & nearby Hero!
	_cast_light = PointLight2D.new()
	_cast_light.name = "UnitDynamicLight"
	_cast_light.texture = NormalMapUtil.get_radial_light_texture()
	_cast_light.texture_scale = 4.6 if is_main_boss else 2.8
	_cast_light.energy = 0.55 if is_main_boss else 0.25
	_cast_light.height = 64.0
	_cast_light.color = Color(0.55, 0.78, 1.0)
	_cast_light.position = sprite_offset
	add_child(_cast_light)


func _set_visual_facing(face_dir: int) -> void:
	_visual_facing = 1 if face_dir >= 0 else -1
	if _sprite != null:
		_sprite.flip_h = (_visual_facing > 0) if sprite_faces_left else (_visual_facing < 0)


func _exit_tree() -> void:
	_cancel_all_telegraphs()
	if is_main_boss:
		GameEvents.boss_unregistered.emit(self)


func _on_enemy_ready() -> void:
	pass


func _get_player() -> Node2D:
	if _player_ref == null or not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player_ref = players[0] as Node2D
	if _player_ref != null and is_instance_valid(_player_ref):
		if aggro_range > 0.0 and global_position.distance_to(_player_ref.global_position) > aggro_range:
			return null
		return _player_ref
	return null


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
	_anim_time += delta
	_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
	_hit_recoil_offset = _hit_recoil_offset.lerp(Vector2.ZERO, minf(1.0, delta * 24.0))
	if status.is_stunned() or stagger.is_staggered:
		_star_angle += delta * 5.0
	_update_sprite_fx()


func _update_sprite_fx() -> void:
	if _sprite == null:
		return
	var breath := sin(_anim_time * 3.4)
	var bob_y := sin(_anim_time * 3.0) * 6.0 if is_floating else 0.0
	var sx := sprite_scale.x * (1.0 + breath * 0.024)
	var sy := sprite_scale.y * (1.0 - breath * 0.024)
	var y_drop := 0.0
	if stagger.is_staggered:
		sx = sprite_scale.x * 1.08
		sy = sprite_scale.y * 0.78
		y_drop = body_size.y * 0.12
	elif _hit_flash_timer > 0.0:
		sx = sprite_scale.x * 1.09
		sy = sprite_scale.y * 0.93
	_sprite.scale = Vector2(sx, sy)
	_sprite.position = sprite_offset + Vector2(0.0, bob_y + y_drop) + _hit_recoil_offset

	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter("hit_flash", clampf(_hit_flash_timer / 0.08, 0.0, 1.0))
		_sprite_mat.set_shader_parameter("stagger_tint", 1.0 if stagger.is_staggered else 0.0)
		_sprite_mat.set_shader_parameter("inner_glow", 0.65 if cast_bar.is_casting else (0.35 if stagger.is_staggered else 0.0))
		if cast_bar.is_casting and cast_bar.current_spell != null:
			var sp := cast_bar.current_spell
			var pulse := 0.55 + 0.45 * sin(_anim_time * 12.0)
			var rcol := sp.get_display_color(SaveManager.is_colorblind_palette())
			_sprite_mat.set_shader_parameter("rim_color", rcol)
			_sprite_mat.set_shader_parameter("rim_strength", pulse)
		elif stagger.is_staggered:
			_sprite_mat.set_shader_parameter("rim_color", Color(1.0, 0.86, 0.28, 1.0))
			_sprite_mat.set_shader_parameter("rim_strength", 0.92)
		elif status.is_stunned():
			_sprite_mat.set_shader_parameter("rim_color", Color(0.75, 0.48, 1.0, 1.0))
			_sprite_mat.set_shader_parameter("rim_strength", 0.78)
		else:
			_sprite_mat.set_shader_parameter("rim_strength", 0.0)

	if _cast_light != null:
		_cast_light.position = _sprite.position
		if cast_bar.is_casting and cast_bar.current_spell != null:
			var sp := cast_bar.current_spell
			var ccol := sp.get_display_color(SaveManager.is_colorblind_palette())
			var p := cast_bar.get_progress()
			_cast_light.color = ccol
			_cast_light.energy = (0.62 if is_main_boss else 0.48) + 0.22 * p
			_cast_light.texture_scale = (4.8 if is_main_boss else 3.2) + 0.8 * p
		elif stagger.is_staggered:
			_cast_light.color = Color(1.0, 0.86, 0.28)
			_cast_light.energy = 0.78
			_cast_light.texture_scale = 4.8
		else:
			_cast_light.color = Color(0.55, 0.78, 1.0)
			_cast_light.energy = 0.34 if is_main_boss else 0.16
			_cast_light.texture_scale = 3.8 if is_main_boss else 2.4


func _on_hit_received(attack: CombatAttack) -> void:
	if health.is_dead:
		return

	_hit_flash_timer = 0.085
	var push_dir := Vector2.RIGHT
	if attack.knockback.length_squared() > 1.0:
		push_dir = attack.knockback.normalized()
	elif attack.source != null and is_instance_valid(attack.source):
		var away := global_position - attack.source.global_position
		if away.length_squared() > 1.0:
			push_dir = away.normalized()
	var jolt_mag := 6.5 if (attack.can_interrupt or attack.stun_duration > 0.0) else 4.2
	_hit_recoil_offset = (push_dir * jolt_mag).limit_length(8.0)

	var is_bonus_window := stagger.is_staggered
	var dealt := health.apply_damage(attack.damage)
	if dealt > 0.0:
		if attack.source != null and attack.source.is_in_group("player"):
			GameEvents.player_damage_dealt.emit(dealt, is_bonus_window)
		var num_col := Color(1.0, 0.88, 0.28) if is_bonus_window else Color.WHITE
		var num_scale := 1.28 if is_bonus_window else 0.94
		CombatFeel.spawn_text(
			global_position + Vector2(randf_range(-18.0, 18.0), -body_size.y * 0.55),
			"%d" % int(roundf(dealt)),
			num_col,
			num_scale
		)
		CombatVfx.spawn_streaks(global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-16.0, 10.0)), push_dir, 0.75, num_col, 7 if is_bonus_window else 5, 160.0, 400.0, 4.0 if is_bonus_window else 3.2, 0.22)
		SfxSynth.play(&"hit", 0.09, -2.5 if is_bonus_window else -3.5)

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
			CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.85), label, Color(0.85, 0.65, 1.0), 1.18)
		elif immune_to_hard_stun and uses_stagger_bar and not stagger.is_staggered and not did_interrupt:
			CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.85), "重削韧!", Color(0.75, 0.88, 1.0), 1.05)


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
	SfxSynth.play_pitched(&"interrupt", streak_pitch, 0.02, 3.8 if is_last_sec else 3.2)
	if is_last_sec:
		SfxSynth.play_pitched(&"last_second_interrupt", streak_pitch, 0.01, 2.8)
	CombatFeel.hitstop(0.105 if is_last_sec else 0.085, 0.035)
	CombatFeel.shake(13.0 if is_last_sec else 10.5, 0.28)
	CombatFeel.zoom_punch(0.072 if is_last_sec else 0.040, 0.26)
	CombatFeel.chroma_pulse(0.018 if is_last_sec else 0.011, 0.28 if is_last_sec else 0.20)
	if is_last_sec:
		CombatFeel.impact_frame(Color(1.0, 0.94, 0.36), 0.085)
	else:
		CombatFeel.impact_frame(Color(0.32, 0.95, 1.0), 0.055)
	CombatFeel.screen_flash(Color(1.0, 0.92, 0.35, 0.30) if is_last_sec else Color(0.24, 0.90, 1.0, 0.18), 0.24)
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
	SfxSynth.play(&"stagger_break", 0.02, 3.2)
	CombatFeel.hitstop(0.095, 0.04)
	CombatFeel.shake(12.0, 0.32)
	CombatFeel.zoom_punch(0.058, 0.30)
	CombatFeel.chroma_pulse(0.016, 0.28)
	CombatFeel.impact_frame(Color(1.0, 0.88, 0.32), 0.08)
	CombatFeel.screen_flash(Color(1.0, 0.86, 0.28, 0.24), 0.26)
	CombatVfx.spawn_stagger_break(global_position)
	Input.start_joy_vibration(0, 0.45, 0.75, 0.22)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -body_size.y * 0.95), "破防! 1.5x 易伤 (%.0fs)" % duration, Color(1.0, 0.84, 0.25), 1.38)


func _on_stagger_recovered() -> void:
	health.incoming_damage_multiplier = 1.0


func _on_died() -> void:
	cast_bar.force_cancel()
	_cancel_all_telegraphs()
	if is_main_boss:
		SfxSynth.play(&"boss_finisher", 0.01, 2.8)
		CombatFeel.hitstop(0.115, 0.045)
		CombatFeel.slow_motion(0.45, 0.22)
		CombatFeel.zoom_punch(0.08, 0.48)
		CombatFeel.chroma_pulse(0.020, 0.36)
		CombatFeel.impact_frame(Color(0.45, 1.0, 0.80), 0.11)
		CombatFeel.screen_flash(Color(0.38, 1.0, 0.72, 0.28), 0.38)
		CombatVfx.spawn_boss_death_nova(global_position)
	else:
		SfxSynth.play(&"boss_defeat", 0.02, 2.0)
		CombatFeel.hitstop(0.08, 0.06)
		CombatVfx.spawn_stagger_break(global_position)
	CombatFeel.shake(13.0, 0.36)
	CombatFeel.spawn_text(global_position + Vector2(0.0, -40.0), "%s 击败!" % display_name, Color(0.4, 1.0, 0.72), 1.45)
	defeated.emit(self)
	queue_free()


func _draw_status_overlays() -> void:
	# Soft ground contact shadow beneath unit
	var shadow_y := body_size.y * 0.5 + (6.0 if is_floating else 1.0)
	var shadow_rx := body_size.x * 0.65
	draw_set_transform(Vector2(0.0, shadow_y), 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, shadow_rx, Color(0.02, 0.03, 0.07, 0.52))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Blender 3D Beveled Metallic Magic Circle Flipbook when casting (high raid-boss spectacle & readability!)
	if cast_bar.is_casting and cast_bar.current_spell != null:
		var sp := cast_bar.current_spell
		var ccol := sp.get_display_color(SaveManager.is_colorblind_palette())
		var p := cast_bar.get_progress()
		var diam := maxf(body_size.x, body_size.y) * (1.72 + 0.28 * p)
		var circle_center := sprite_offset + Vector2(0.0, 4.0)
		draw_circle(circle_center, diam * 0.46, Color(ccol.r, ccol.g, ccol.b, 0.10))
		var frame_idx := int(_anim_time * 14.0) % 12
		var fw := float(TEX_CAST_CIRCLE_3D.get_width()) / 12.0
		var fh := float(TEX_CAST_CIRCLE_3D.get_height())
		var src_rect := Rect2(float(frame_idx) * fw, 0.0, fw, fh)
		var dst_rect := Rect2(circle_center - Vector2(diam * 0.5, diam * 0.5), Vector2(diam, diam))
		draw_texture_rect_region(TEX_CAST_CIRCLE_3D, dst_rect, src_rect, Color(ccol.r, ccol.g, ccol.b, 0.92))

	# Overhead mini HP & Stagger bar for non-main-boss enemies (anchored cleanly above sprite crown)
	var crown_y := _get_visual_top_y()
	if not is_main_boss:
		var w := maxf(58.0, body_size.x + 16.0)
		var top_y := crown_y - 16.0
		draw_rect(Rect2(-w * 0.5 - 1.5, top_y - 1.5, w + 3.0, 9.0), Color(0.04, 0.06, 0.11, 0.92))
		draw_rect(Rect2(-w * 0.5, top_y, w * health.get_ratio(), 6.0), Color(0.95, 0.28, 0.38))
		draw_rect(Rect2(-w * 0.5, top_y, w * health.get_ratio(), 2.0), Color(1.0, 0.65, 0.72, 0.6))
		if uses_stagger_bar:
			draw_rect(Rect2(-w * 0.5, top_y + 7.5, w, 3.0), Color(0.10, 0.12, 0.18, 0.92))
			var st_col := Color(1.0, 0.85, 0.25) if stagger.is_staggered else Color(0.92, 0.95, 1.0)
			draw_rect(Rect2(-w * 0.5, top_y + 7.5, w * stagger.get_ratio(), 3.0), st_col)

	# Spinning stun / stagger stars
	if status.is_stunned() or stagger.is_staggered:
		var orbit_center := Vector2(0.0, crown_y - 12.0)
		for i in 3:
			var a := _star_angle + i * (TAU / 3.0)
			var p := orbit_center + Vector2(cos(a) * 24.0, sin(a) * 7.0)
			draw_circle(p, 4.5, Color(1.0, 0.88, 0.25))
			draw_circle(p, 2.2, Color.WHITE)
