class_name ArenaController
extends Node2D

enum EncounterMode { ELITE_ONLY, BOSS_ONLY, GAUNTLET, VAELK_ONLY, RAGG_ONLY, TRAINING_ROOM, TWINS_ONLY, TUTORIAL, ARCHON_ONLY }

const FLOOR_Y := 638.0
const ARENA_W := 1280.0
const ARENA_H := 720.0
const TEX_ARENA_BG := preload("res://assets/backgrounds/sanctum_arena_bg.jpg")
const TEX_PLAT_MID := preload("res://assets/env/platform_mid.png")
const TEX_PLAT_P2 := preload("res://assets/env/platform_p2.png")
const POST_FX_SHADER := preload("res://assets/shaders/arena_post_fx.gdshader")

var _camera: Camera2D
var _player: PlayerController
var _hud: CombatHUD
var _pause_overlay: PauseOverlay
var _tutorial_ctrl: TutorialController = null
var _entities_root: Node2D
var _p2_platforms: Array[StaticBody2D] = []
var _p2_platforms_active: bool = false
var _pillars: Array[ArenaPillar] = []
var _pillars_active: bool = false
var _active_boss: EnemyBase = null

var _post_fx_layer: CanvasLayer = null
var _post_fx_mat: ShaderMaterial = null
var _chroma_strength: float = 0.0
var _chroma_timer: float = 0.0
var _chroma_duration: float = 0.2
var _impact_flash_timer: float = 0.0
var _impact_flash_duration: float = 0.08
var _impact_flash_color: Color = Color(1.0, 0.94, 0.45)

var _biome_tint: Color = Color(0.92, 0.97, 1.06)
var _target_biome_tint: Color = Color(0.92, 0.97, 1.06)
var _biome_ray_col: Color = Color(0.28, 0.80, 1.0)
var _target_biome_ray_col: Color = Color(0.28, 0.80, 1.0)
var _biome_floor_col: Color = Color(0.36, 0.78, 1.0)
var _target_biome_floor_col: Color = Color(0.36, 0.78, 1.0)
var _biome_kind: StringName = &"default"
var _phase_intensity: float = 0.0

var _current_mode: EncounterMode = EncounterMode.GAUNTLET
var _gauntlet_stage: int = 0
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.25
var _camera_kick_offset: Vector2 = Vector2.ZERO
var _camera_focus_offset: Vector2 = Vector2.ZERO
var _zoom_punch_extra: float = 0.0
var _zoom_punch_timer: float = 0.0
var _zoom_punch_duration: float = 0.22
var _env_time: float = 0.0
var _ambient_motes: Array[Dictionary] = []
var _affix_explosive_timer: float = 5.0
var _affix_volcanic_timer: float = 4.0
var _affix_grievous_timer: float = 2.0


func _ready() -> void:
	_build_camera()
	_build_arena_geometry()

	_entities_root = Node2D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_player = PlayerController.new()
	_player.name = "Player"
	_player.free_mouse_aim = bool(SaveManager.get_setting("free_mouse_aim", false))
	_entities_root.add_child(_player)

	_build_sanctum_pillars()
	CombatVfx.attach_to_world(self)
	_build_post_fx_layer()

	_hud = CombatHUD.new()
	_hud.name = "CombatHUD"
	_hud.layer = 10
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.banner_restart_requested.connect(func() -> void: _start_mode(_current_mode))
	_hud.banner_lobby_requested.connect(_return_to_lobby)

	_pause_overlay = PauseOverlay.new()
	_pause_overlay.name = "PauseOverlay"
	add_child(_pause_overlay)
	_pause_overlay.restart_requested.connect(func() -> void: _start_mode(_current_mode))
	_pause_overlay.difficulty_cycled.connect(_on_cycle_difficulty)
	_pause_overlay.talent_cycled.connect(_on_cycle_talent)
	_pause_overlay.aim_toggled.connect(_on_toggle_aim)
	_pause_overlay.shake_toggled.connect(_on_toggle_shake)
	_pause_overlay.colorblind_toggled.connect(_on_toggle_colorblind)
	_pause_overlay.sfx_toggled.connect(_on_toggle_sfx)
	_pause_overlay.bgm_toggled.connect(_on_toggle_bgm)
	_pause_overlay.return_to_lobby_requested.connect(_return_to_lobby)

	GameEvents.floating_text_requested.connect(_on_floating_text_requested)
	GameEvents.camera_shake_requested.connect(_on_camera_shake_requested)
	GameEvents.camera_zoom_punch_requested.connect(_on_camera_zoom_punch_requested)
	GameEvents.camera_kick_requested.connect(_on_camera_kick_requested)
	GameEvents.chroma_pulse_requested.connect(_on_chroma_pulse_requested)
	GameEvents.impact_frame_requested.connect(_on_impact_frame_requested)
	GameEvents.boss_registered.connect(_on_boss_registered_biome)
	GameEvents.boss_unregistered.connect(_on_boss_unregistered_biome)
	GameEvents.player_died.connect(_on_player_died)
	GameEvents.arena_phase_changed.connect(_on_arena_phase_changed)

	var initial_mode: EncounterMode = EncounterMode.GAUNTLET
	if CombatStats.pending_encounter_mode >= 0:
		initial_mode = CombatStats.pending_encounter_mode as EncounterMode
		CombatStats.pending_encounter_mode = -1
	_start_mode(initial_mode)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.physical_keycode == KEY_F11:
			toggle_fullscreen()
			return
		if key_ev.physical_keycode == KEY_ESCAPE:
			_pause_overlay.toggle_menu()
			return
		if _pause_overlay.is_open:
			return
		if key_ev.physical_keycode == KEY_T:
			_start_mode(EncounterMode.TUTORIAL)
		elif key_ev.physical_keycode == KEY_0:
			_start_mode(EncounterMode.TRAINING_ROOM)
		elif key_ev.physical_keycode == KEY_1:
			_start_mode(EncounterMode.ELITE_ONLY)
		elif key_ev.physical_keycode == KEY_2:
			_start_mode(EncounterMode.BOSS_ONLY)
		elif key_ev.physical_keycode == KEY_3:
			_start_mode(EncounterMode.VAELK_ONLY)
		elif key_ev.physical_keycode == KEY_4:
			_start_mode(EncounterMode.RAGG_ONLY)
		elif key_ev.physical_keycode == KEY_5:
			_start_mode(EncounterMode.TWINS_ONLY)
		elif key_ev.physical_keycode == KEY_6:
			_start_mode(EncounterMode.ARCHON_ONLY)
		elif key_ev.physical_keycode == KEY_7:
			_start_mode(EncounterMode.GAUNTLET)
		elif key_ev.physical_keycode == KEY_TAB:
			_on_cycle_difficulty()
		elif key_ev.physical_keycode == KEY_B:
			_on_cycle_talent()
		elif key_ev.physical_keycode == KEY_V:
			var lbl := CombatStats.cycle_affix_preset()
			_start_mode(_current_mode)
			CombatFeel.spawn_text(Vector2(640.0, 210.0), lbl, Color(1.0, 0.72, 0.28), 1.35)
		elif key_ev.physical_keycode == KEY_F:
			_on_toggle_aim()
		elif key_ev.physical_keycode == KEY_M:
			_on_toggle_bgm()
		elif key_ev.physical_keycode == KEY_H:
			if _hud != null:
				_hud.toggle_help_overlay()
	if not _pause_overlay.is_open and event.is_action_pressed("restart"):
		_start_mode(_current_mode)


func toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _on_cycle_difficulty() -> void:
	var new_tier := CombatStats.cycle_difficulty()
	var prof := DifficultyConfig.get_profile(new_tier)
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	_start_mode(_current_mode)
	CombatFeel.spawn_text(Vector2(640.0, 210.0), "难度切换: [%s]" % prof["name"], prof["color"], 1.45)


func _on_cycle_talent() -> void:
	var new_spec := CombatStats.cycle_talent()
	var t_prof := TalentBuild.get_profile(new_spec)
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	_player.apply_talent_profile(t_prof)
	CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -76.0), "流派切换: %s (%s)" % [t_prof["name"], t_prof["summary"]], t_prof["color"], 1.25)


func _on_toggle_aim() -> void:
	_player.free_mouse_aim = not _player.free_mouse_aim
	SaveManager.set_setting("free_mouse_aim", _player.free_mouse_aim)
	var lbl := "360° 鼠标自由瞄准" if _player.free_mouse_aim else "8向 跑轰瞄准"
	CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -64.0), "瞄准模式: %s" % lbl, Color(0.45, 0.94, 1.0), 1.15)


func _on_toggle_shake() -> void:
	var next_val := not SaveManager.is_screen_shake_enabled()
	SaveManager.set_setting("screen_shake_enabled", next_val)
	if not next_val:
		_shake_timer = 0.0
		_shake_intensity = 0.0
		_zoom_punch_timer = 0.0
		_zoom_punch_extra = 0.0


func _on_toggle_colorblind() -> void:
	var next_val := not SaveManager.is_colorblind_palette()
	SaveManager.set_setting("colorblind_palette", next_val)


func _on_toggle_sfx() -> void:
	SaveManager.set_setting("sfx_muted", not SfxSynth.muted)


func _on_toggle_bgm() -> void:
	var next_muted := not BgmSynth.muted
	SaveManager.set_setting("bgm_muted", next_muted)
	CombatFeel.spawn_text(Vector2(640.0, 180.0), "BGM: %s" % ("已静音" if next_muted else "已开启"), Color(0.82, 0.88, 0.96), 1.15)


func _return_to_lobby() -> void:
	get_tree().paused = false
	BgmSynth.set_intensity(0)
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")


func _process(delta: float) -> void:
	_env_time += delta
	_biome_tint = _biome_tint.lerp(_target_biome_tint, minf(1.0, delta * 2.4))
	_biome_ray_col = _biome_ray_col.lerp(_target_biome_ray_col, minf(1.0, delta * 2.4))
	_biome_floor_col = _biome_floor_col.lerp(_target_biome_floor_col, minf(1.0, delta * 2.4))

	if _ambient_motes.is_empty():
		for i in range(40):
			_ambient_motes.append({
				"pos": Vector2(randf_range(50.0, ARENA_W - 50.0), randf_range(40.0, FLOOR_Y - 12.0)),
				"vy": randf_range(-26.0, -9.0),
				"drift": randf_range(0.5, 1.9),
				"phase": randf_range(0.0, TAU),
				"r": randf_range(1.4, 3.4),
				"gold": (i % 3 == 0),
			})
	for mote: Dictionary in _ambient_motes:
		var p: Vector2 = mote["pos"]
		p.y += float(mote["vy"]) * (1.0 + _phase_intensity * 0.45) * delta
		p.x += sin(_env_time * float(mote["drift"]) + float(mote["phase"])) * 12.0 * delta
		if p.y < 24.0:
			p.y = FLOOR_Y - 8.0
			p.x = randf_range(50.0, ARENA_W - 50.0)
		mote["pos"] = p
	queue_redraw()

	# Smooth directional camera kick & Trauma-squared damped shake
	_camera_kick_offset = _camera_kick_offset.lerp(Vector2.ZERO, minf(1.0, delta * 18.0))
	var shake_vec := Vector2.ZERO
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var norm := clampf(_shake_timer / maxf(0.05, _shake_duration), 0.0, 1.0)
		var mag := _shake_intensity * (norm * norm)
		shake_vec = Vector2(
			sin(_env_time * 92.0) * mag * 0.7 + randf_range(-mag * 0.35, mag * 0.35),
			cos(_env_time * 79.0) * mag * 0.7 + randf_range(-mag * 0.35, mag * 0.35)
		)

	# Subtle dynamic combat framing toward Player + Boss midpoint (strictly clamped within 1280x720)
	var desired_focus := Vector2.ZERO
	if _player != null and is_instance_valid(_player):
		var focus_pt := _player.global_position
		if _active_boss != null and is_instance_valid(_active_boss) and not _active_boss.health.is_dead:
			focus_pt = focus_pt.lerp(_active_boss.global_position, 0.48)
		desired_focus = Vector2(
			clampf((focus_pt.x - ARENA_W * 0.5) * 0.038, -14.0, 14.0),
			clampf((focus_pt.y - ARENA_H * 0.5) * 0.025, -8.0, 8.0)
		)
	_camera_focus_offset = _camera_focus_offset.lerp(desired_focus, minf(1.0, delta * 4.5))

	var base_zoom := 1.022 # 2.2% framing overscan guarantees dynamic offset & shake never reveal empty margins
	var punch_z := 0.0
	if _zoom_punch_timer > 0.0:
		_zoom_punch_timer = maxf(0.0, _zoom_punch_timer - delta)
		var t := clampf(_zoom_punch_timer / maxf(0.01, _zoom_punch_duration), 0.0, 1.0)
		punch_z = _zoom_punch_extra * (t * t)
	var final_zoom := base_zoom + punch_z
	_camera.zoom = Vector2(final_zoom, final_zoom)

	var max_ox := maxf(0.0, (ARENA_W * 0.5) * (1.0 - 1.0 / final_zoom))
	var max_oy := maxf(0.0, (ARENA_H * 0.5) * (1.0 - 1.0 / final_zoom))
	var total_off := _camera_focus_offset + _camera_kick_offset + shake_vec
	_camera.offset = Vector2(clampf(total_off.x, -max_ox, max_ox), clampf(total_off.y, -max_oy, max_oy))

	# Tick Full-Screen Post-Process Shader uniforms
	if _chroma_timer > 0.0:
		_chroma_timer = maxf(0.0, _chroma_timer - delta)
	if _impact_flash_timer > 0.0:
		_impact_flash_timer = maxf(0.0, _impact_flash_timer - delta)
	if _post_fx_mat != null:
		var c_frac := (_chroma_timer / maxf(0.01, _chroma_duration)) if _chroma_timer > 0.0 else 0.0
		var i_frac := (_impact_flash_timer / maxf(0.01, _impact_flash_duration)) if _impact_flash_timer > 0.0 else 0.0
		var low_hp := 0.0
		if _player != null and is_instance_valid(_player) and not _player.health.is_dead:
			var hr := _player.health.get_ratio()
			if hr <= 0.32:
				low_hp = clampf((0.32 - hr) / 0.24, 0.2, 1.0)
		_post_fx_mat.set_shader_parameter("biome_tint", Vector3(_biome_tint.r, _biome_tint.g, _biome_tint.b))
		_post_fx_mat.set_shader_parameter("chroma_strength", _chroma_strength * c_frac * c_frac)
		_post_fx_mat.set_shader_parameter("impact_flash", i_frac)
		_post_fx_mat.set_shader_parameter("impact_color", Vector3(_impact_flash_color.r, _impact_flash_color.g, _impact_flash_color.b))
		_post_fx_mat.set_shader_parameter("low_hp_pulse", low_hp)

	_tick_mythic_plus_affixes(delta)


func _tick_mythic_plus_affixes(delta: float) -> void:
	if not CombatStats.encounter_active or CombatStats.active_affixes.is_empty():
		return
	if _current_mode == EncounterMode.TUTORIAL or _current_mode == EncounterMode.TRAINING_ROOM:
		return
	if _player == null or not is_instance_valid(_player) or _player.health.is_dead:
		return

	var mods := CombatStats.get_affix_modifiers()
	if bool(mods["has_explosive"]):
		_affix_explosive_timer -= delta
		if _affix_explosive_timer <= 0.0:
			_affix_explosive_timer = 6.5
			var orb_count := 0
			for child in _entities_root.get_children():
				if child is ExplosiveOrb:
					orb_count += 1
			if orb_count < 2:
				var orb := ExplosiveOrb.new()
				orb.global_position = Vector2(randf_range(340.0, 940.0), randf_range(490.0, 565.0))
				_entities_root.add_child(orb)

	if bool(mods["has_volcanic"]):
		_affix_volcanic_timer -= delta
		if _affix_volcanic_timer <= 0.0:
			_affix_volcanic_timer = 4.8
			var diff := CombatStats.get_difficulty_profile()
			var atk := CombatAttack.make(18.0 * float(diff["damage_mult"]), null, 0.0, false, 0.0, Vector2(0.0, -180.0), &"volcanic_plume")
			var plume := TelegraphZone.new()
			plume.setup_circle(Vector2(_player.global_position.x, FLOOR_Y - 12.0), 54.0, 0.95, 0.18, atk, true, Color(1.0, 0.44, 0.14), &"laser")
			_entities_root.add_child(plume)

	if bool(mods["has_grievous"]):
		if _player.health.get_ratio() < 0.80:
			_affix_grievous_timer -= delta
			if _affix_grievous_timer <= 0.0:
				_affix_grievous_timer = 2.0
				var dealt := _player.health.apply_damage(2.5)
				if dealt > 0.0:
					CombatStats.record_player_hit(&"grievous_bleed", dealt, _player.health.current_hp)
					GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)
					CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -44.0), "-3 重伤", Color(0.88, 0.34, 0.96), 0.92)
		else:
			_affix_grievous_timer = 2.0


func _on_camera_zoom_punch_requested(zoom_delta: float, duration: float) -> void:
	if not SaveManager.is_screen_shake_enabled():
		return
	_zoom_punch_extra = maxf(_zoom_punch_extra, clampf(zoom_delta, 0.0, 0.14))
	_zoom_punch_duration = maxf(0.05, duration)
	_zoom_punch_timer = maxf(_zoom_punch_timer, _zoom_punch_duration)


func _build_camera() -> void:
	_camera = Camera2D.new()
	_camera.position = Vector2(ARENA_W * 0.5, ARENA_H * 0.5)
	_camera.enabled = true
	add_child(_camera)


func _build_arena_geometry() -> void:
	# Floor & Side Walls (Layer 1 = World)
	_add_solid_rect(Vector2(ARENA_W * 0.5, FLOOR_Y + 42.0), Vector2(ARENA_W, 84.0), false)
	_add_solid_rect(Vector2(18.0, ARENA_H * 0.5), Vector2(36.0, ARENA_H), false)
	_add_solid_rect(Vector2(ARENA_W - 18.0, ARENA_H * 0.5), Vector2(36.0, ARENA_H), false)
	_add_solid_rect(Vector2(ARENA_W * 0.5, -20.0), Vector2(ARENA_W, 40.0), false)

	# Always-available mid-height tactical one-way platform
	_add_solid_rect(Vector2(640.0, 505.0), Vector2(220.0, 16.0), true)

	# Phase 2 high floating one-way platforms (raised when Boss enters Phase 2!)
	_p2_platforms.append(_add_solid_rect(Vector2(310.0, 448.0), Vector2(210.0, 16.0), true))
	_p2_platforms.append(_add_solid_rect(Vector2(970.0, 448.0), Vector2(210.0, 16.0), true))
	_set_p2_platforms_enabled(false)


func _build_sanctum_pillars() -> void:
	for x_pos: float in [145.0, 1135.0]:
		var pillar := ArenaPillar.new()
		pillar.global_position = Vector2(x_pos, FLOOR_Y)
		add_child(pillar)
		_pillars.append(pillar)
	_set_pillars_enabled(false)


func _set_pillars_enabled(enabled: bool) -> void:
	_pillars_active = enabled
	for pillar in _pillars:
		pillar.visible = enabled
		pillar.set_physics_process(enabled)
		if enabled:
			pillar.reset_intact()
		else:
			pillar.is_intact = false


func _add_solid_rect(center: Vector2, size: Vector2, one_way: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	col.one_way_collision = one_way
	body.add_child(col)
	add_child(body)
	return body


func _set_p2_platforms_enabled(enabled: bool) -> void:
	_p2_platforms_active = enabled
	for plat in _p2_platforms:
		plat.visible = enabled
		var col := plat.get_child(0) as CollisionShape2D
		if col != null:
			col.set_deferred("disabled", not enabled)
	queue_redraw()


func _clear_combat_nodes() -> void:
	if _tutorial_ctrl != null and is_instance_valid(_tutorial_ctrl):
		_tutorial_ctrl.queue_free()
	_tutorial_ctrl = null
	for child in _entities_root.get_children():
		if child != _player:
			child.queue_free()
	for child in get_children():
		if child is FloatingText:
			child.queue_free()
	CombatVfx.clear_all()


func _start_mode(mode: EncounterMode) -> void:
	_current_mode = mode
	_gauntlet_stage = 0
	_affix_explosive_timer = 5.0
	_affix_volcanic_timer = 4.0
	_affix_grievous_timer = 2.0
	CombatFeel.reset_interrupt_streak()
	CombatStats.reset(true)
	_hud.clear_banner()
	_clear_combat_nodes()
	_set_p2_platforms_enabled(false)
	_set_pillars_enabled(false)
	_player.reset_for_encounter(Vector2(240.0, FLOOR_Y - 30.0))

	match mode:
		EncounterMode.TUTORIAL:
			BgmSynth.set_intensity(0)
			_hud.set_mode_label("3 步新手教学关")
			_tutorial_ctrl = TutorialController.new()
			_tutorial_ctrl.name = "TutorialController"
			add_child(_tutorial_ctrl)
			_tutorial_ctrl.tutorial_completed.connect(func() -> void:
				_hud.show_banner("新手教学全部完成!", "按 1-6 进入实战试炼，或按 Esc 返回试炼大厅")
			)
			_tutorial_ctrl.start(_player, _entities_root, FLOOR_Y)
		EncounterMode.TRAINING_ROOM:
			BgmSynth.set_intensity(0)
			_hud.set_mode_label("训练木桩房 (三色读条练习)")
			_spawn_training_room()
		EncounterMode.ELITE_ONLY:
			BgmSynth.set_intensity(1)
			_hud.set_mode_label("精英试炼·奥术巡逻兵")
			_spawn_elite()
		EncounterMode.BOSS_ONLY:
			BgmSynth.set_intensity(1)
			_hud.set_mode_label("Boss 1·虚空织法者")
			_spawn_major_boss()
		EncounterMode.VAELK_ONLY:
			BgmSynth.set_intensity(1)
			_hud.set_mode_label("Boss 2·大裁判官瓦尔克")
			_spawn_vaelk_boss()
		EncounterMode.RAGG_ONLY:
			BgmSynth.set_intensity(1)
			_hud.set_mode_label("Boss 3·炎魔唤法者拉格")
			_spawn_ragg_boss()
		EncounterMode.TWINS_ONLY:
			BgmSynth.set_intensity(2)
			_hud.set_mode_label("Boss 4·双子魔导索尔与露娜")
			_spawn_twins_boss()
		EncounterMode.ARCHON_ONLY:
			BgmSynth.set_intensity(2)
			_hud.set_mode_label("Boss 5·大断法审判长奥术奇点")
			_spawn_archon_boss()
		EncounterMode.GAUNTLET:
			BgmSynth.set_intensity(1)
			_hud.set_mode_label("全连战 (1/6 精英热身)")
			_gauntlet_stage = 1
			_spawn_elite()


func _spawn_training_room() -> void:
	_set_p2_platforms_enabled(true)
	_set_pillars_enabled(true)

	# 1. Cyan-Gold Interruptible dummy on left elevated platform
	var d_cyan := TrainingDummy.new()
	d_cyan.name = "CyanDummy"
	d_cyan.configure_dummy("青金木桩 (L/右键踢断)", SpellData.CastTier.INTERRUPTIBLE, "练习·可踢断读条", 2.4, false)
	d_cyan.global_position = Vector2(310.0, 412.0)
	_entities_root.add_child(d_cyan)

	# 2. Purple Stun-Only Channel dummy on right elevated platform
	var d_purple := TrainingDummy.new()
	d_purple.name = "PurpleDummy"
	d_purple.configure_dummy("紫条木桩 (Q/U击晕)", SpellData.CastTier.STUNNABLE_ONLY, "练习·紫条引导", 3.0, true)
	d_purple.global_position = Vector2(970.0, 412.0)
	_entities_root.add_child(d_purple)

	# 3. Red Uninterruptible ground dummy for pass-through & DPS rotation labbing
	var d_red := TrainingDummy.new()
	d_red.name = "RedDummy"
	d_red.configure_dummy("红条木桩 (穿身走位)", SpellData.CastTier.UNINTERRUPTIBLE, "练习·不可打断", 2.2, false)
	d_red.global_position = Vector2(740.0, FLOOR_Y - 34.0)
	_entities_root.add_child(d_red)

	CombatFeel.spawn_text(Vector2(640.0, 230.0), "训练木桩房：自由切换流派 [B] / 瞄准 [F] / 练习压哨断法!", Color(0.45, 0.94, 1.0), 1.3)


func _spawn_elite() -> void:
	var elite := ArcaneSentinel.new()
	elite.global_position = Vector2(960.0, FLOOR_Y - 38.0)
	_entities_root.add_child(elite)
	elite.defeated.connect(_on_enemy_defeated)


func _spawn_major_boss() -> void:
	var boss := VoidWeaverBoss.new()
	boss.global_position = Vector2(1010.0, FLOOR_Y - 46.0)
	_entities_root.add_child(boss)
	boss.defeated.connect(_on_enemy_defeated)


func _spawn_vaelk_boss() -> void:
	_set_pillars_enabled(true)
	var vaelk := InquisitorVaelkBoss.new()
	vaelk.global_position = Vector2(960.0, FLOOR_Y - 46.0)
	_entities_root.add_child(vaelk)
	vaelk.defeated.connect(_on_enemy_defeated)


func _spawn_ragg_boss() -> void:
	_set_pillars_enabled(false)
	var ragg := FlamecallerRaggBoss.new()
	ragg.global_position = Vector2(980.0, FLOOR_Y - 46.0)
	_entities_root.add_child(ragg)
	ragg.defeated.connect(_on_enemy_defeated)


func _spawn_twins_boss() -> void:
	_set_pillars_enabled(false)
	var twins := TwinArcanistsBoss.new()
	twins.global_position = Vector2(1020.0, FLOOR_Y - 44.0)
	_entities_root.add_child(twins)
	twins.defeated.connect(_on_enemy_defeated)


func _spawn_archon_boss() -> void:
	_set_pillars_enabled(false)
	var archon := ArchonSingularityBoss.new()
	archon.global_position = Vector2(1030.0, FLOOR_Y - 48.0)
	_entities_root.add_child(archon)
	archon.defeated.connect(_on_enemy_defeated)


func _on_enemy_defeated(enemy: EnemyBase) -> void:
	if _player.health.is_dead:
		return
	if _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 1 and enemy is ArcaneSentinel:
		_gauntlet_stage = 2
		_hud.set_mode_label("全连战 (2/6 虚空织法者)")
		_player.health.heal(45.0)
		GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)
		CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -56.0), "+45 HP 恢复!", Color(0.35, 1.0, 0.65), 1.2)
		var t := get_tree().create_timer(1.4)
		t.timeout.connect(func() -> void:
			if _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 2 and not _player.health.is_dead:
				_spawn_major_boss()
		)
	elif _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 2 and enemy is VoidWeaverBoss:
		_gauntlet_stage = 3
		_set_p2_platforms_enabled(false)
		_hud.set_mode_label("全连战 (3/6 大裁判官瓦尔克)")
		_player.health.heal(60.0)
		GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)
		CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -56.0), "+60 HP 恢复! 瓦尔克登场!", Color(1.0, 0.88, 0.35), 1.25)
		var t2 := get_tree().create_timer(1.5)
		t2.timeout.connect(func() -> void:
			if _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 3 and not _player.health.is_dead:
				_spawn_vaelk_boss()
		)
	elif _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 3 and enemy is InquisitorVaelkBoss:
		_gauntlet_stage = 4
		_set_p2_platforms_enabled(false)
		_set_pillars_enabled(false)
		_hud.set_mode_label("全连战 (4/6 炎魔唤法者拉格)")
		_player.health.heal(60.0)
		GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)
		CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -56.0), "+60 HP 恢复! 拉格登场!", Color(1.0, 0.45, 0.18), 1.3)
		var t3 := get_tree().create_timer(1.5)
		t3.timeout.connect(func() -> void:
			if _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 4 and not _player.health.is_dead:
				_spawn_ragg_boss()
		)
	elif _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 4 and enemy is FlamecallerRaggBoss:
		_gauntlet_stage = 5
		_set_p2_platforms_enabled(false)
		_hud.set_mode_label("全连战 (5/6 双子魔导)")
		_player.health.heal(65.0)
		GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)
		CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -56.0), "+65 HP 恢复! 双子魔导登场!", Color(0.95, 0.60, 1.0), 1.35)
		var t4 := get_tree().create_timer(1.5)
		t4.timeout.connect(func() -> void:
			if _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 5 and not _player.health.is_dead:
				_spawn_twins_boss()
		)
	elif _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 5 and enemy is TwinArcanistsBoss:
		_gauntlet_stage = 6
		_set_p2_platforms_enabled(false)
		_hud.set_mode_label("全连战 (6/6 奥术奇点)")
		_player.health.heal(75.0)
		GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)
		CombatFeel.spawn_text(_player.global_position + Vector2(0.0, -56.0), "+75 HP 恢复! 终极审判长降临!", Color(0.45, 0.94, 1.0), 1.4)
		var t5 := get_tree().create_timer(1.6)
		t5.timeout.connect(func() -> void:
			if _current_mode == EncounterMode.GAUNTLET and _gauntlet_stage == 6 and not _player.health.is_dead:
				_spawn_archon_boss()
		)
	elif enemy is ArchonSingularityBoss or enemy is TwinArcanistsBoss or enemy is FlamecallerRaggBoss or enemy is InquisitorVaelkBoss or enemy is VoidWeaverBoss or _current_mode == EncounterMode.ELITE_ONLY:
		GameEvents.encounter_cleared.emit(enemy.display_name)
		var rec_res := SaveManager.record_encounter_clear(_get_current_encounter_key(), CombatStats.get_summary())
		var tags := PackedStringArray()
		if bool(rec_res.get("is_new_best_grade", false)):
			tags.append("★新最佳评级")
		if bool(rec_res.get("is_new_best_time", false)):
			tags.append("★新速通纪录")
		if bool(rec_res.get("earned_no_hit_now", false)):
			tags.append("★无伤徽章解锁")
		var suffix := ("  " + " ".join(tags)) if not tags.is_empty() else ""
		_hud.show_banner("试炼通过!" + suffix, "已击败 %s — 按 R 重开 / Esc 暂停与返回大厅" % enemy.display_name)


func _get_current_encounter_key() -> String:
	match _current_mode:
		EncounterMode.ELITE_ONLY:
			return "elite"
		EncounterMode.BOSS_ONLY:
			return "void_weaver"
		EncounterMode.VAELK_ONLY:
			return "vaelk"
		EncounterMode.RAGG_ONLY:
			return "ragg"
		EncounterMode.TWINS_ONLY:
			return "twins"
		EncounterMode.ARCHON_ONLY:
			return "archon"
		_:
			return "gauntlet"


func _build_post_fx_layer() -> void:
	_post_fx_layer = CanvasLayer.new()
	_post_fx_layer.name = "PostFxLayer"
	_post_fx_layer.layer = 8
	var rect := ColorRect.new()
	rect.name = "PostFxRect"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	if POST_FX_SHADER != null:
		_post_fx_mat = ShaderMaterial.new()
		_post_fx_mat.shader = POST_FX_SHADER
		rect.material = _post_fx_mat
	_post_fx_layer.add_child(rect)
	add_child(_post_fx_layer)


func _on_boss_registered_biome(boss: Node2D) -> void:
	if boss is EnemyBase:
		_active_boss = boss as EnemyBase
	_phase_intensity = 0.0
	var boss_sub := "ARCANE SANCTUM GUARDIAN"
	if boss is VoidWeaverBoss:
		_biome_kind = &"void"
		boss_sub = "VOID WEAVER  //  高台双线断法试炼"
		_target_biome_tint = Color(1.02, 0.86, 1.18)
		_target_biome_ray_col = Color(0.76, 0.36, 1.0)
		_target_biome_floor_col = Color(0.80, 0.44, 1.0)
	elif boss is InquisitorVaelkBoss:
		_biome_kind = &"vaelk"
		boss_sub = "HIGH INQUISITOR  //  圣枪撞柱与双控裁决"
		_target_biome_tint = Color(1.12, 0.94, 0.84)
		_target_biome_ray_col = Color(1.0, 0.78, 0.28)
		_target_biome_floor_col = Color(1.0, 0.68, 0.28)
	elif boss is FlamecallerRaggBoss:
		_biome_kind = &"ragg"
		boss_sub = "FLAMECALLER  //  灼热连线与熔核火环"
		_target_biome_tint = Color(1.18, 0.86, 0.74)
		_target_biome_ray_col = Color(1.0, 0.44, 0.16)
		_target_biome_floor_col = Color(1.0, 0.52, 0.20)
	elif boss is TwinArcanistsBoss:
		_biome_kind = &"twins"
		boss_sub = "TWIN ARCANISTS  //  日月共享血池与同步读条"
		_target_biome_tint = Color(1.04, 0.98, 1.06)
		_target_biome_ray_col = Color(1.0, 0.84, 0.38)
		_target_biome_floor_col = Color(0.38, 0.86, 1.0)
	elif boss is ArchonSingularityBoss:
		_biome_kind = &"archon"
		boss_sub = "ARCHON OF SINGULARITY  //  终极三阶段奇点裁决"
		_target_biome_tint = Color(0.86, 0.98, 1.16)
		_target_biome_ray_col = Color(0.28, 0.92, 1.0)
		_target_biome_floor_col = Color(0.36, 0.92, 1.0)
	else:
		_biome_kind = &"default"
		_target_biome_tint = Color(0.92, 0.97, 1.06)
		_target_biome_ray_col = Color(0.28, 0.80, 1.0)
		_target_biome_floor_col = Color(0.36, 0.78, 1.0)

	# Switch BGM scale/theme to match active Boss
	if BgmSynth.has_method("set_boss_theme"):
		BgmSynth.set_boss_theme(_biome_kind)

	# Cinematic Boss Entrance: sky-piercing light pillar + cathedral brass horn + non-blocking Title Ribbon!
	if _active_boss != null and is_instance_valid(_active_boss):
		CombatVfx.spawn_boss_phase_burst(_active_boss.global_position, _target_biome_ray_col)
		SfxSynth.play(&"boss_intro", 0.02, 0.5)
		CombatFeel.shake(6.5, 0.24)
		if _hud != null and _hud.has_method("show_cinematic_ribbon"):
			_hud.show_cinematic_ribbon(_active_boss.display_name, boss_sub, _target_biome_ray_col, 2.0)


func _on_boss_unregistered_biome(boss: Node2D) -> void:
	if _active_boss == boss:
		_active_boss = null


func _on_arena_phase_changed(new_phase: int) -> void:
	if new_phase >= 2:
		_set_p2_platforms_enabled(true)
		_phase_intensity = clampf(float(new_phase - 1) * 0.55, 0.5, 1.0)
		if _active_boss != null and is_instance_valid(_active_boss):
			CombatVfx.spawn_boss_phase_burst(_active_boss.global_position, _target_biome_ray_col)
			if _hud != null and _hud.has_method("show_cinematic_ribbon"):
				var p_title := "PHASE %d  //  机制升级" % new_phase
				var p_sub := "高台浮空阵展开 · 压迫升级" if new_phase == 2 else "终极狂暴阶段 · 全力断法与破防!"
				_hud.show_cinematic_ribbon(p_title, p_sub, _target_biome_ray_col, 1.65)
		CombatFeel.chroma_pulse(0.015, 0.32)


func _on_player_died() -> void:
	CombatFeel.chroma_pulse(0.018, 0.38)
	_hud.show_banner("你已阵亡", "点击下方按钮或按 R 重开 / Tab 切难度")


func _on_floating_text_requested(world_pos: Vector2, text: String, color: Color, scale_mult: float) -> void:
	var ft := FloatingText.new()
	ft.setup(world_pos, text, color, scale_mult)
	add_child(ft)


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	if not SaveManager.is_screen_shake_enabled():
		return
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(0.05, duration)
	_shake_timer = maxf(_shake_timer, duration)


func _on_camera_kick_requested(kick_vec: Vector2) -> void:
	if not SaveManager.is_screen_shake_enabled():
		return
	_camera_kick_offset = (_camera_kick_offset + kick_vec).limit_length(18.0)


func _on_chroma_pulse_requested(strength: float, duration: float) -> void:
	if not SaveManager.is_screen_shake_enabled():
		return
	_chroma_strength = maxf(_chroma_strength, clampf(strength, 0.0, 0.026))
	_chroma_duration = maxf(0.05, duration)
	_chroma_timer = maxf(_chroma_timer, duration)


func _on_impact_frame_requested(color: Color, duration: float) -> void:
	if not SaveManager.is_screen_shake_enabled():
		return
	_impact_flash_color = color
	_impact_flash_duration = maxf(0.03, duration)
	_impact_flash_timer = maxf(_impact_flash_timer, duration)


func _draw() -> void:
	# 1. High-craft Gothic-Arcane Sanctum Cathedral backdrop aligned to FLOOR_Y
	draw_texture_rect(TEX_ARENA_BG, Rect2(0.0, 0.0, ARENA_W, ARENA_H), false)

	# 2. Bespoke Boss-Specific Cathedral Stage Set-Pieces (makes every Boss arena unmistakable!)
	_draw_boss_stage_props()

	# 3. Volumetric Gothic Rose-Window God Rays tinted dynamically to active Boss Biome!
	var ray_pulse := 0.72 + 0.28 * sin(_env_time * 1.55)
	var ray_a := (0.048 + 0.028 * _phase_intensity) * ray_pulse
	var rc := _biome_ray_col
	var ray_polys := [
		PackedVector2Array([Vector2(540.0, 220.0), Vector2(635.0, 220.0), Vector2(440.0, FLOOR_Y), Vector2(265.0, FLOOR_Y)]),
		PackedVector2Array([Vector2(605.0, 215.0), Vector2(675.0, 215.0), Vector2(720.0, FLOOR_Y), Vector2(560.0, FLOOR_Y)]),
		PackedVector2Array([Vector2(645.0, 220.0), Vector2(740.0, 220.0), Vector2(1015.0, FLOOR_Y), Vector2(840.0, FLOOR_Y)]),
	]
	for poly: PackedVector2Array in ray_polys:
		draw_colored_polygon(poly, Color(rc.r, rc.g, rc.b, ray_a))

	# Breathing stained-glass rose window halo
	draw_circle(Vector2(640.0, 325.0), 158.0, Color(rc.r, rc.g, rc.b, 0.055 + 0.035 * ray_pulse))
	draw_circle(Vector2(640.0, 325.0), 84.0, Color(rc.r, rc.g, rc.b, 0.045 * ray_pulse))

	# 4. Soft atmospheric floor bounce mist & Boss biome reflection strip
	draw_rect(Rect2(32.0, FLOOR_Y - 40.0, ARENA_W - 64.0, 40.0), Color(rc.r * 0.45, rc.g * 0.45, rc.b * 0.52, 0.13 + 0.05 * _phase_intensity))

	# 5. Drifting luminous mana motes & embers tinted by Boss Biome
	for mote: Dictionary in _ambient_motes:
		var mp: Vector2 = mote["pos"]
		var mr: float = mote["r"]
		var mc: Color = Color(1.0, 0.86, 0.44) if bool(mote.get("gold", false)) else _biome_ray_col.lightened(0.2)
		var tw := 0.45 + 0.55 * sin(_env_time * 3.0 + float(mote["phase"]))
		draw_circle(mp, mr * 2.5, Color(mc.r, mc.g, mc.b, 0.16 * tw))
		draw_circle(mp, mr, Color(mc.r, mc.g, mc.b, 0.72 * tw))

	# 6. Subtle obsidian cathedral pillar framing at edges
	draw_rect(Rect2(0.0, 0.0, 32.0, ARENA_H), Color(0.03, 0.04, 0.08, 0.88))
	draw_line(Vector2(32.0, 0.0), Vector2(32.0, FLOOR_Y), Color(_biome_floor_col.r, _biome_floor_col.g, _biome_floor_col.b, 0.48), 2.0)
	draw_rect(Rect2(ARENA_W - 32.0, 0.0, 32.0, ARENA_H), Color(0.03, 0.04, 0.08, 0.88))
	draw_line(Vector2(ARENA_W - 32.0, 0.0), Vector2(ARENA_W - 32.0, FLOOR_Y), Color(_biome_floor_col.r, _biome_floor_col.g, _biome_floor_col.b, 0.48), 2.0)

	# 7. Crisp luminous combat deck line + subtle pulsing stone runes
	draw_line(Vector2(32.0, FLOOR_Y), Vector2(ARENA_W - 32.0, FLOOR_Y), Color(_biome_floor_col.r, _biome_floor_col.g, _biome_floor_col.b, 0.65), 2.2)
	var rune_a := 0.22 + 0.16 * sin(_env_time * 2.6)
	for rx in range(110, 1200, 140):
		var fx := float(rx)
		draw_line(Vector2(fx - 14.0, FLOOR_Y + 6.0), Vector2(fx + 14.0, FLOOR_Y + 6.0), Color(_biome_floor_col.r, _biome_floor_col.g, _biome_floor_col.b, rune_a), 2.0)

	# 8. Sculpted hovering mid one-way platform
	_draw_platform_visual(Vector2(640.0, 505.0), Vector2(240.0, 68.0), TEX_PLAT_MID, _biome_floor_col)

	# 9. Phase 2 glowing floating platforms
	if _p2_platforms_active:
		_draw_platform_visual(Vector2(310.0, 448.0), Vector2(230.0, 68.0), TEX_PLAT_P2, Color(0.84, 0.44, 1.0))
		_draw_platform_visual(Vector2(970.0, 448.0), Vector2(230.0, 68.0), TEX_PLAT_P2, Color(0.84, 0.44, 1.0))


func _draw_boss_stage_props() -> void:
	var pulse := 0.5 + 0.5 * sin(_env_time * 2.4)
	match _biome_kind:
		&"void":
			# Tall vertical eldritch Void Tears with jagged obsidian cores & orbiting violet runes
			for rx: float in [235.0, 1045.0]:
				var c := Vector2(rx, 248.0 + sin(_env_time * 1.6 + rx) * 7.0)
				for ring_i in range(3):
					var rr := 66.0 - float(ring_i) * 16.0
					draw_circle(c, rr, Color(0.54, 0.14, 0.92, (0.045 + 0.025 * pulse) * float(ring_i + 1)))
				draw_set_transform(c, 0.0, Vector2(0.46, 1.0))
				draw_circle(Vector2.ZERO, 52.0, Color(0.03, 0.01, 0.08, 0.82))
				draw_arc(Vector2.ZERO, 54.0, _env_time * 0.9, _env_time * 0.9 + PI * 1.6, 28, Color(0.84, 0.42, 1.0, 0.62), 3.0)
				draw_arc(Vector2.ZERO, 38.0, -_env_time * 1.4, -_env_time * 1.4 + PI * 1.35, 22, Color(1.0, 0.38, 0.78, 0.65), 2.2)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var crack := PackedVector2Array([
					c + Vector2(0.0, -48.0), c + Vector2(-4.0, -18.0),
					c + Vector2(5.0, 6.0), c + Vector2(-3.0, 28.0), c + Vector2(0.0, 48.0),
				])
				draw_polyline(crack, Color(0.95, 0.80, 1.0, 0.85), 2.8, true)
				for k in range(3):
					var ang: float = _env_time * 1.25 + float(k) * (TAU / 3.0) + rx * 0.01
					var shard := c + Vector2(cos(ang) * 34.0, sin(ang) * 58.0)
					draw_colored_polygon(PackedVector2Array([shard + Vector2(0.0, -5.0), shard + Vector2(3.5, 0.0), shard + Vector2(0.0, 5.0), shard + Vector2(-3.5, 0.0)]), Color(0.90, 0.56, 1.0, 0.78))
		&"vaelk":
			# Twin crimson-gold cathedral banners flanking the rose window
			for bx: float in [365.0, 915.0]:
				var sway := sin(_env_time * 1.9 + bx * 0.01) * 4.0
				var banner := PackedVector2Array([
					Vector2(bx - 24.0, 130.0), Vector2(bx + 24.0, 130.0),
					Vector2(bx + 22.0 + sway, 340.0), Vector2(bx + sway, 376.0),
					Vector2(bx - 22.0 + sway, 340.0),
				])
				draw_colored_polygon(banner, Color(0.46, 0.08, 0.14, 0.62))
				draw_polyline(PackedVector2Array([banner[0], banner[1], banner[2], banner[3], banner[4], banner[0]]), Color(0.98, 0.80, 0.34, 0.65), 2.0, true)
				draw_line(Vector2(bx, 165.0), Vector2(bx + sway * 0.7, 305.0), Color(1.0, 0.86, 0.38, 0.55), 3.0)
				draw_line(Vector2(bx - 14.0, 215.0), Vector2(bx + 14.0, 215.0), Color(1.0, 0.86, 0.38, 0.55), 3.0)
		&"ragg":
			# Incandescent molten floor fissures + twin floor-anchored gothic iron fire braziers
			var lava_a := 0.44 + 0.28 * pulse + 0.2 * _phase_intensity
			for fx: float in [220.0, 490.0, 790.0, 1060.0]:
				var pts := PackedVector2Array([
					Vector2(fx - 46.0, FLOOR_Y + 4.0), Vector2(fx - 14.0, FLOOR_Y + 14.0),
					Vector2(fx + 16.0, FLOOR_Y + 7.0), Vector2(fx + 48.0, FLOOR_Y + 18.0),
				])
				draw_polyline(pts, Color(1.0, 0.32, 0.08, lava_a * 0.45), 9.0, true)
				draw_polyline(pts, Color(1.0, 0.58, 0.14, lava_a * 0.88), 4.0, true)
				draw_polyline(pts, Color(1.0, 0.94, 0.64, lava_a * 0.85), 1.5, true)
			for bx: float in [148.0, 1132.0]:
				var bowl := Vector2(bx, FLOOR_Y - 78.0)
				var flick: float = sin(_env_time * 10.5 + bx * 0.07) * 4.0
				# Soft multi-ring fire glow (zero hard edge)
				for gi in range(4):
					var gr := 78.0 - float(gi) * 16.0 + pulse * 4.0
					draw_circle(bowl + Vector2(0.0, -24.0), gr, Color(1.0, 0.38, 0.10, 0.032 * float(gi + 1)))
				# Animated flame tongues
				var flame_outer := PackedVector2Array([
					bowl + Vector2(-18.0, -6.0), bowl + Vector2(-10.0, -34.0 + flick),
					bowl + Vector2(0.0, -52.0 - flick), bowl + Vector2(11.0, -32.0 + flick * 0.6),
					bowl + Vector2(18.0, -6.0),
				])
				var flame_core := PackedVector2Array([
					bowl + Vector2(-9.0, -6.0), bowl + Vector2(-3.0, -24.0 - flick * 0.5),
					bowl + Vector2(2.0, -32.0 + flick * 0.4), bowl + Vector2(9.0, -6.0),
				])
				draw_colored_polygon(flame_outer, Color(1.0, 0.48, 0.12, 0.78))
				draw_colored_polygon(flame_core, Color(1.0, 0.94, 0.58, 0.90))
				# Sculpted obsidian-iron pedestal anchored firmly onto FLOOR_Y
				draw_rect(Rect2(bx - 16.0, FLOOR_Y - 12.0, 32.0, 12.0), Color(0.11, 0.10, 0.14, 0.96))
				draw_rect(Rect2(bx - 7.0, FLOOR_Y - 68.0, 14.0, 56.0), Color(0.13, 0.11, 0.16, 0.96))
				draw_line(Vector2(bx - 5.0, FLOOR_Y - 66.0), Vector2(bx - 5.0, FLOOR_Y - 12.0), Color(1.0, 0.54, 0.22, 0.32), 1.5)
				var basin := PackedVector2Array([
					bowl + Vector2(-26.0, -8.0), bowl + Vector2(26.0, -8.0),
					bowl + Vector2(16.0, 12.0), bowl + Vector2(-16.0, 12.0),
				])
				draw_colored_polygon(basin, Color(0.14, 0.12, 0.16, 0.96))
				draw_polyline(PackedVector2Array([basin[0], basin[1], basin[2], basin[3], basin[0]]), Color(1.0, 0.62, 0.24, 0.55), 1.6, true)
		&"twins":
			# Solar-Lunar Eclipse Astrolabe framing the stained-glass rose window
			var center := Vector2(640.0, 325.0)
			draw_arc(center, 184.0, PI * 0.5, PI * 1.5, 36, Color(1.0, 0.82, 0.28, 0.32 + 0.12 * pulse), 3.0)
			draw_arc(center, 184.0, -PI * 0.5, PI * 0.5, 36, Color(0.32, 0.88, 1.0, 0.32 + 0.12 * pulse), 3.0)
			for k in range(6):
				var ang := PI * 0.65 + float(k) * (PI * 0.7 / 5.0)
				draw_line(center + Vector2.from_angle(ang) * 188.0, center + Vector2.from_angle(ang) * 214.0, Color(1.0, 0.84, 0.32, 0.30), 2.2)
		&"archon":
			# Rotating Celestial Singularity Orrery (3 concentric golden-cyan astrolabe rings!)
			var center := Vector2(640.0, 325.0)
			var spd := 1.0 + _phase_intensity * 1.4
			draw_arc(center, 196.0, _env_time * 0.45 * spd, _env_time * 0.45 * spd + PI * 1.65, 48, Color(0.32, 0.92, 1.0, 0.28 + 0.12 * pulse), 2.5)
			draw_arc(center, 168.0, -_env_time * 0.7 * spd, -_env_time * 0.7 * spd + PI * 1.4, 42, Color(1.0, 0.86, 0.36, 0.32), 2.0)
			draw_arc(center, 224.0, _env_time * 0.28 * spd + 1.0, _env_time * 0.28 * spd + PI * 1.25, 48, Color(0.76, 0.42, 1.0, 0.22 + 0.12 * _phase_intensity), 2.0)
			for k in range(4):
				var a := _env_time * 0.45 * spd + float(k) * (PI * 0.5)
				var orb := center + Vector2.from_angle(a) * 196.0
				draw_circle(orb, 6.0, Color(0.45, 0.96, 1.0, 0.65))
				draw_circle(orb, 2.5, Color.WHITE)


func _draw_platform_visual(center: Vector2, draw_size: Vector2, tex: Texture2D, glow_col: Color) -> void:
	var hover := sin(_env_time * 2.6 + center.x * 0.01) * 2.0
	var rect := Rect2(Vector2(center.x - draw_size.x * 0.5, center.y - 17.0 + hover), draw_size)
	draw_circle(Vector2(center.x, center.y + 18.0 + hover), 48.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.16))
	draw_texture_rect(tex, rect, false)
