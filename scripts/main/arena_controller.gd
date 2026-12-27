class_name ArenaController
extends Node2D

enum EncounterMode { ELITE_ONLY, BOSS_ONLY, GAUNTLET, VAELK_ONLY, RAGG_ONLY, TRAINING_ROOM, TWINS_ONLY, TUTORIAL, ARCHON_ONLY }

const FLOOR_Y := 638.0
const ARENA_W := 1280.0
const ARENA_H := 720.0
const CORRIDOR_LEFT_X := -2240.0
const SHRINE_X := -340.0
const FOG_GATE_X := -56.0

const TEX_ARENA_BG := preload("res://assets/backgrounds/sanctum_arena_bg.jpg")
const TEX_BG_ACT2 := preload("res://assets/backgrounds/bg_act2_crimson.jpg")
const TEX_BG_ACT3 := preload("res://assets/backgrounds/bg_act3_molten.jpg")
const TEX_BG_ACT4 := preload("res://assets/backgrounds/bg_act4_eclipse.jpg")
const TEX_BG_ACT5 := preload("res://assets/backgrounds/bg_act5_singularity.jpg")
const TEX_PLAT_MID := preload("res://assets/env/platform_mid.png")
const TEX_PLAT_P2 := preload("res://assets/env/platform_p2.png")
const TEX_HEALING_SHRINE := preload("res://assets/env/healing_shrine.png")
const TEX_BOSS_GATE := preload("res://assets/env/boss_fog_gate.png")
const TEX_FG_CATHEDRAL := preload("res://assets/parallax/fg_cathedral_pillars.png")
const TEX_FG_FOUNDRY := preload("res://assets/parallax/fg_foundry_girders.png")
const TEX_FG_OBSERVATORY := preload("res://assets/parallax/fg_observatory_gears.png")
const TEX_FG_SINGULARITY := preload("res://assets/parallax/fg_singularity_monoliths.png")
const TEX_VFX_FOG_PORTAL := preload("res://assets/vfx/vfx_fog_portal_strip.png")
const TEX_VFX_SINGULARITY := preload("res://assets/vfx/vfx_singularity_vortex_strip.png")
const POST_FX_SHADER := preload("res://assets/shaders/arena_post_fx.gdshader")

var _lit_plat_mid: Texture2D = null
var _lit_plat_p2: Texture2D = null
var _lit_shrine: Texture2D = null
var _lit_boss_gate: Texture2D = null

var _canvas_mod: CanvasModulate = null
var _biome_key_light: PointLight2D = null
var _biome_accent_light: PointLight2D = null
var _shrine_light: PointLight2D = null
var _fog_gate_light: PointLight2D = null
var _fg_parallax_node: Node2D = null

var _camera: Camera2D
var _player: PlayerController
var _hud: CombatHUD
var _pause_overlay: PauseOverlay
var _tutorial_ctrl: TutorialController = null
var _entities_root: Node2D
var _left_arena_wall: StaticBody2D = null
var _p2_platforms: Array[StaticBody2D] = []
var _p2_platforms_active: bool = false
var _corridor_platforms: Array[StaticBody2D] = []
var _corridor_plat_visuals: Array[Dictionary] = []
var _pillars: Array[ArenaPillar] = []
var _pillars_active: bool = false
var _active_boss: EnemyBase = null

# v2.0 Full Horizontal Scrolling Campaign Stage State
var campaign_act: int = 0 # 0 = direct arena/boss rush, 1..5 = full scrolling campaign act
var campaign_boss_locked: bool = false
var _shrine_used: bool = false
var _hazard_timer: float = 1.6
var _camera_world_x: float = 640.0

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
	_lit_plat_mid = NormalMapUtil.wrap_lit_texture(TEX_PLAT_MID, "res://assets/normals/platform_mid_n.png", 0.50)
	_lit_plat_p2 = NormalMapUtil.wrap_lit_texture(TEX_PLAT_P2, "res://assets/normals/platform_p2_n.png", 0.54)
	_lit_shrine = NormalMapUtil.wrap_lit_texture(TEX_HEALING_SHRINE, "res://assets/normals/healing_shrine_n.png", 0.60)
	_lit_boss_gate = NormalMapUtil.wrap_lit_texture(TEX_BOSS_GATE, "res://assets/normals/boss_fog_gate_n.png", 0.52)

	_build_camera()
	_build_arena_geometry()
	_build_lighting_rig()

	_entities_root = Node2D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_player = PlayerController.new()
	_player.name = "Player"
	_player.free_mouse_aim = bool(SaveManager.get_setting("free_mouse_aim", false))
	_entities_root.add_child(_player)

	_build_sanctum_pillars()
	CombatVfx.attach_to_world(self)
	_build_fg_parallax_layer()
	_build_post_fx_layer()

	_hud = CombatHUD.new()
	_hud.name = "CombatHUD"
	_hud.layer = 10
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.banner_restart_requested.connect(_restart_current_run)
	_hud.banner_lobby_requested.connect(_return_to_lobby)
	if _hud.has_signal("banner_next_act_requested"):
		_hud.banner_next_act_requested.connect(_advance_next_campaign_act)

	_pause_overlay = PauseOverlay.new()
	_pause_overlay.name = "PauseOverlay"
	add_child(_pause_overlay)
	_pause_overlay.restart_requested.connect(_restart_current_run)
	_pause_overlay.phase_jump_requested.connect(practice_jump_phase)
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

	if CombatStats.pending_campaign_act >= 1 and CombatStats.pending_campaign_act <= 5:
		var act_to_start := CombatStats.pending_campaign_act
		CombatStats.pending_campaign_act = 0
		CombatStats.pending_encounter_mode = -1
		start_campaign_act(act_to_start)
	else:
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
		elif key_ev.physical_keycode == KEY_P:
			practice_jump_phase()
		elif key_ev.physical_keycode == KEY_H:
			if _hud != null:
				_hud.toggle_help_overlay()
	if not _pause_overlay.is_open and event.is_action_pressed("restart"):
		_restart_current_run()
	elif not _pause_overlay.is_open and event is InputEventKey and event.pressed and not event.echo:
		var kev2 := event as InputEventKey
		if kev2.physical_keycode == KEY_N and campaign_act >= 1 and campaign_act < 5 and _hud != null and _hud.has_next_act_banner():
			_advance_next_campaign_act()


func practice_jump_phase() -> bool:
	var single_boss_modes := [
		EncounterMode.BOSS_ONLY,
		EncounterMode.VAELK_ONLY,
		EncounterMode.RAGG_ONLY,
		EncounterMode.TWINS_ONLY,
		EncounterMode.ARCHON_ONLY,
	]
	if not single_boss_modes.has(_current_mode) or (campaign_act > 0 and not campaign_boss_locked):
		CombatFeel.spawn_text(Vector2(_camera_world_x, 220.0), "阶段练习仅在单挑 Boss 战中可用（按 2-6 选择 Boss）", Color(0.76, 0.86, 0.98), 1.1)
		return false
	if _active_boss == null or not is_instance_valid(_active_boss) or _active_boss.health.is_dead:
		return false

	var is_three_phase := (_active_boss is InquisitorVaelkBoss or _active_boss is ArchonSingularityBoss)
	var cur_phase := int(_active_boss.get("phase")) if _active_boss.get("phase") != null else 1
	var target_ratio := -1.0
	var target_phase := cur_phase + 1
	if is_three_phase:
		if cur_phase == 1:
			target_ratio = 0.64
			target_phase = 2
		elif cur_phase == 2:
			target_ratio = 0.29
			target_phase = 3
	else:
		if cur_phase == 1:
			target_ratio = 0.49
			target_phase = 2

	if target_ratio < 0.0:
		CombatFeel.spawn_text(Vector2(_camera_world_x, 215.0), "已处于最终阶段 P%d（按 R 可重新练习）" % cur_phase, Color(1.0, 0.86, 0.36), 1.15)
		return false

	CombatStats.practice_phase_jump_used = true
	if _player != null and is_instance_valid(_player) and not _player.health.is_dead:
		_player.health.reset_full(_player.health.max_hp)
		_player.charge_ability.reset_full()
		_player._kick_cd = 0.0
		_player._spell_cd = 0.0
		GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)

	var desired_hp := _active_boss.health.max_hp * target_ratio
	var dmg_needed := maxf(1.0, _active_boss.health.current_hp - desired_hp)
	_active_boss.health.apply_damage(dmg_needed)
	SfxSynth.play(&"skill_ready", 0.02, 0.5)
	CombatFeel.spawn_text(Vector2(_camera_world_x, 210.0), "阶段练习直跳 → P%d（已回满状态 · 不计纪录）" % target_phase, Color(1.0, 0.88, 0.34), 1.3)
	return true


func _restart_current_run() -> void:
	if campaign_act >= 1 and campaign_act <= 5:
		start_campaign_act(campaign_act)
	else:
		_start_mode(_current_mode)


func _advance_next_campaign_act() -> void:
	if campaign_act >= 1 and campaign_act < 5:
		start_campaign_act(campaign_act + 1)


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
	_restart_current_run()
	CombatFeel.spawn_text(Vector2(_camera_world_x, 210.0), "难度切换: [%s]" % prof["name"], prof["color"], 1.45)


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
	CombatFeel.spawn_text(Vector2(_camera_world_x, 180.0), "BGM: %s" % ("已静音" if next_muted else "已开启"), Color(0.82, 0.88, 0.96), 1.15)


func _return_to_lobby() -> void:
	get_tree().paused = false
	BgmSynth.set_boss_theme(&"default")
	BgmSynth.set_intensity(0)
	CombatStats.pending_menu_view = &"map" if campaign_act >= 1 else &"boss_rush"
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

	# Smooth horizontal scrolling Camera2D in Campaign Corridor, locking cleanly to 640.0 inside Boss Chamber
	var target_cam_x := ARENA_W * 0.5
	if campaign_act > 0 and not campaign_boss_locked and _player != null and is_instance_valid(_player):
		target_cam_x = clampf(_player.global_position.x + 115.0, CORRIDOR_LEFT_X + ARENA_W * 0.5, ARENA_W * 0.5)
	_camera_world_x = lerpf(_camera_world_x, target_cam_x, minf(1.0, delta * 7.2))
	_camera.position = Vector2(_camera_world_x, ARENA_H * 0.5)

	# Subtle dynamic combat framing toward Player + Boss midpoint (clamped within active viewport)
	var desired_focus := Vector2.ZERO
	if _player != null and is_instance_valid(_player):
		var focus_pt := _player.global_position
		if _active_boss != null and is_instance_valid(_active_boss) and not _active_boss.health.is_dead:
			focus_pt = focus_pt.lerp(_active_boss.global_position, 0.48)
		desired_focus = Vector2(
			clampf((focus_pt.x - _camera_world_x) * 0.038, -14.0, 14.0),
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

	# Tick Campaign Corridor Shrine, Hazards & Boss Fog Gate
	if campaign_act > 0 and not campaign_boss_locked:
		_tick_campaign_corridor(delta)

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

	_tick_lighting_rig()
	if _fg_parallax_node != null and is_instance_valid(_fg_parallax_node):
		_fg_parallax_node.queue_redraw()
	_tick_mythic_plus_affixes(delta)


func _tick_campaign_corridor(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or _player.health.is_dead:
		return

	# Update top-center Campaign Stage Progress Bar in HUD
	var prog := clampf((_player.global_position.x - (CORRIDOR_LEFT_X + 120.0)) / absf(CORRIDOR_LEFT_X + 120.0), 0.0, 1.0)
	var alive_mobs := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(n) and n is EnemyBase and not (n as EnemyBase).health.is_dead:
			alive_mobs += 1
	if _hud != null and _hud.has_method("set_campaign_progress"):
		_hud.set_campaign_progress(true, _get_act_title(campaign_act), prog, alive_mobs, _shrine_used)

	# Interactive Sanctum Healing Crystal Shrine at SHRINE_X (-340)
	if not _shrine_used and absf(_player.global_position.x - SHRINE_X) <= 84.0:
		_shrine_used = true
		_player.health.heal(_player.health.max_hp)
		_player.charge_ability.grant_charge(_player.charge_ability.max_charges)
		_player.overcharge_ready = true
		GameEvents.player_damaged.emit(_player.health.current_hp, _player.health.max_hp)
		SfxSynth.play(&"skill_ready", 0.02, 2.5)
		CombatVfx.spawn_boss_phase_burst(Vector2(SHRINE_X, FLOOR_Y - 40.0), Color(0.28, 1.0, 0.72))
		CombatFeel.spawn_text(Vector2(SHRINE_X, FLOOR_Y - 140.0), "★ 圣殿泉水祝福：生命全满 · 蓄力重炮就绪!", Color(0.35, 1.0, 0.76), 1.35)

	# Act 3 Molten Foundry corridor magma floor vents
	if campaign_act == 3 and _player.global_position.x < -460.0:
		_hazard_timer -= delta
		if _hazard_timer <= 0.0:
			_hazard_timer = 2.6
			var vent_x := clampf(_player.global_position.x + randf_range(-60.0, 120.0), CORRIDOR_LEFT_X + 180.0, -500.0)
			var atk := CombatAttack.make(16.0, null, 0.0, false, 0.0, Vector2(0.0, -180.0), &"magma_circle")
			var vent := TelegraphZone.new()
			vent.setup_circle(Vector2(vent_x, FLOOR_Y - 14.0), 62.0, 0.95, 0.22, atk, true, Color(1.0, 0.38, 0.14), &"laser")
			_entities_root.add_child(vent)

	# Stepping through the Boss Fog Gate seals the chamber and begins the Boss Fight!
	if _player.global_position.x >= 84.0:
		_enter_campaign_boss_chamber()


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
				var base_x := clampf(_camera_world_x, CORRIDOR_LEFT_X + 640.0, ARENA_W * 0.5)
				orb.global_position = Vector2(base_x + randf_range(-280.0, 280.0), randf_range(490.0, 565.0))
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
	# Extended Floor & Ceiling spanning Campaign Corridor (-2240..0) + Boss Sanctum Chamber (0..1280)
	var total_w := ARENA_W - CORRIDOR_LEFT_X + 160.0
	var center_x := (CORRIDOR_LEFT_X + ARENA_W) * 0.5
	_add_solid_rect(Vector2(center_x, FLOOR_Y + 42.0), Vector2(total_w, 84.0), false)
	_add_solid_rect(Vector2(center_x, -20.0), Vector2(total_w, 40.0), false)

	# Far-left corridor wall + Right arena wall + Toggleable Boss Chamber Gate Wall (x = 18.0)
	_add_solid_rect(Vector2(CORRIDOR_LEFT_X - 18.0, ARENA_H * 0.5), Vector2(36.0, ARENA_H), false)
	_left_arena_wall = _add_solid_rect(Vector2(18.0, ARENA_H * 0.5), Vector2(36.0, ARENA_H), false)
	_add_solid_rect(Vector2(ARENA_W - 18.0, ARENA_H * 0.5), Vector2(36.0, ARENA_H), false)

	# Always-available mid-height tactical one-way platform inside Boss Chamber
	_add_solid_rect(Vector2(640.0, 505.0), Vector2(220.0, 16.0), true)

	# Phase 2 high floating one-way platforms (raised when Boss enters Phase 2!)
	_p2_platforms.append(_add_solid_rect(Vector2(310.0, 448.0), Vector2(210.0, 16.0), true))
	_p2_platforms.append(_add_solid_rect(Vector2(970.0, 448.0), Vector2(210.0, 16.0), true))
	_set_p2_platforms_enabled(false)


func _set_left_arena_wall_enabled(enabled: bool) -> void:
	if _left_arena_wall == null:
		return
	var col := _left_arena_wall.get_child(0) as CollisionShape2D
	if col != null:
		col.set_deferred("disabled", not enabled)


func _clear_corridor_platforms() -> void:
	for p in _corridor_platforms:
		if is_instance_valid(p):
			p.queue_free()
	_corridor_platforms.clear()
	_corridor_plat_visuals.clear()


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
	_clear_corridor_platforms()
	for child in _entities_root.get_children():
		if child != _player:
			child.queue_free()
	for child in get_children():
		if child is FloatingText:
			child.queue_free()
	CombatVfx.clear_all()


func _start_mode(mode: EncounterMode) -> void:
	campaign_act = 0
	campaign_boss_locked = true
	_shrine_used = false
	_camera_world_x = ARENA_W * 0.5
	_camera.position = Vector2(_camera_world_x, ARENA_H * 0.5)
	_set_left_arena_wall_enabled(true)
	if _hud != null and _hud.has_method("set_campaign_progress"):
		_hud.set_campaign_progress(false, "", 0.0, 0, false)

	_current_mode = mode
	_gauntlet_stage = 0
	_affix_explosive_timer = 5.0
	_affix_volcanic_timer = 4.0
	_affix_grievous_timer = 2.0
	CombatFeel.reset_interrupt_streak()
	CombatStats.reset(true)
	_hud.clear_banner()
	if _hud.has_method("set_campaign_progress"):
		_hud.set_campaign_progress(false, "", 0.0, 0, false)
	_clear_combat_nodes()
	_set_p2_platforms_enabled(false)
	_set_pillars_enabled(false)
	_player.reset_for_encounter(Vector2(240.0, FLOOR_Y - 30.0))

	match mode:
		EncounterMode.TUTORIAL:
			_biome_kind = &"default"
			BgmSynth.set_boss_theme(&"default")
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
			_biome_kind = &"default"
			BgmSynth.set_boss_theme(&"default")
			BgmSynth.set_intensity(0)
			_hud.set_mode_label("训练木桩房 (三色读条练习)")
			_spawn_training_room()
		EncounterMode.ELITE_ONLY:
			_biome_kind = &"void"
			BgmSynth.set_boss_theme(&"default")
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
			_biome_kind = &"void"
			BgmSynth.set_intensity(1)
			_hud.set_mode_label("全连战 (1/6 精英热身)")
			_gauntlet_stage = 1
			_spawn_elite()


func start_campaign_act(act: int) -> void:
	campaign_act = clampi(act, 1, 5)
	campaign_boss_locked = false
	_shrine_used = false
	_hazard_timer = 1.8
	_gauntlet_stage = 0
	_affix_explosive_timer = 5.0
	_affix_volcanic_timer = 4.0
	_affix_grievous_timer = 2.0

	match campaign_act:
		1:
			_current_mode = EncounterMode.BOSS_ONLY
		2:
			_current_mode = EncounterMode.VAELK_ONLY
		3:
			_current_mode = EncounterMode.RAGG_ONLY
		4:
			_current_mode = EncounterMode.TWINS_ONLY
		_:
			_current_mode = EncounterMode.ARCHON_ONLY

	CombatFeel.reset_interrupt_streak()
	CombatStats.reset(true)
	_hud.clear_banner()
	_clear_combat_nodes()
	_set_p2_platforms_enabled(false)
	_set_pillars_enabled(campaign_act == 2)
	_set_left_arena_wall_enabled(false)

	_apply_act_biome(campaign_act)
	_player.reset_for_encounter(Vector2(CORRIDOR_LEFT_X + 160.0, FLOOR_Y - 30.0))
	_camera_world_x = CORRIDOR_LEFT_X + ARENA_W * 0.5
	_camera.position = Vector2(_camera_world_x, ARENA_H * 0.5)

	_build_campaign_corridor(campaign_act)
	var title := _get_act_title(campaign_act)
	_hud.set_mode_label(title)
	if _hud != null and _hud.has_method("show_cinematic_ribbon"):
		_hud.show_cinematic_ribbon(title, _get_act_subtitle(campaign_act), _target_biome_ray_col, 2.2)
	SfxSynth.play(&"boss_intro", 0.02, -1.5)


func _get_act_title(act: int) -> String:
	match act:
		1:
			return "第一幕 · 幽影长廊"
		2:
			return "第二幕 · 猩红裁判所"
		3:
			return "第三幕 · 熔核锻炉"
		4:
			return "第四幕 · 日月星象塔"
		_:
			return "第五幕 · 奥术奇点圣坛"


func _get_act_subtitle(act: int) -> String:
	match act:
		1:
			return "ACT I  //  肃清虚空守卫 · 穿越圣殿雾门讨伐艾尔德"
		2:
			return "ACT II  //  打断祭司祈祷 · 迎战大裁判官瓦尔克"
		3:
			return "ACT III  //  跨越熔岩地热 · 击晕火灵直面炎魔拉格"
		4:
			return "ACT IV  //  登临星象高台 · 挑战日月双子魔导"
		_:
			return "ACT V  //  突破圣坛禁军 · 终结大断法审判长奥术奇点"


func _apply_act_biome(act: int) -> void:
	_phase_intensity = 0.0
	match act:
		1:
			_biome_kind = &"void"
			_target_biome_tint = Color(1.02, 0.88, 1.16)
			_target_biome_ray_col = Color(0.76, 0.36, 1.0)
			_target_biome_floor_col = Color(0.80, 0.44, 1.0)
		2:
			_biome_kind = &"vaelk"
			_target_biome_tint = Color(1.10, 0.94, 0.84)
			_target_biome_ray_col = Color(1.0, 0.78, 0.28)
			_target_biome_floor_col = Color(1.0, 0.68, 0.28)
		3:
			_biome_kind = &"ragg"
			_target_biome_tint = Color(1.16, 0.86, 0.76)
			_target_biome_ray_col = Color(1.0, 0.44, 0.16)
			_target_biome_floor_col = Color(1.0, 0.52, 0.20)
		4:
			_biome_kind = &"twins"
			_target_biome_tint = Color(1.02, 0.98, 1.08)
			_target_biome_ray_col = Color(1.0, 0.84, 0.38)
			_target_biome_floor_col = Color(0.38, 0.86, 1.0)
		_:
			_biome_kind = &"archon"
			_target_biome_tint = Color(0.88, 0.98, 1.16)
			_target_biome_ray_col = Color(0.28, 0.92, 1.0)
			_target_biome_floor_col = Color(0.36, 0.92, 1.0)
	_biome_tint = _target_biome_tint
	_biome_ray_col = _target_biome_ray_col
	_biome_floor_col = _target_biome_floor_col
	BgmSynth.set_boss_theme(_biome_kind)
	BgmSynth.set_intensity(1)


func _add_corridor_platform(center: Vector2, width: float, use_p2_style: bool = false) -> void:
	var body := _add_solid_rect(center, Vector2(width, 16.0), true)
	_corridor_platforms.append(body)
	_corridor_plat_visuals.append({
		"center": center,
		"width": width + 24.0,
		"p2": use_p2_style,
	})


func _spawn_corridor_mob(mob: EnemyBase, pos: Vector2, hp_scale: float = 0.62) -> void:
	mob.aggro_range = 700.0
	mob.max_hp = mob.max_hp * hp_scale
	mob.global_position = pos
	_entities_root.add_child(mob)


func _build_campaign_corridor(act: int) -> void:
	# Multi-tier sculpted gothic platforming path from x=-2240 toward Boss Fog Gate x=-56
	_add_corridor_platform(Vector2(-1800.0, 486.0), 210.0, false)
	_add_corridor_platform(Vector2(-1480.0, 412.0), 220.0, act == 1 or act == 5)
	_add_corridor_platform(Vector2(-1140.0, 486.0), 230.0, false)
	_add_corridor_platform(Vector2(-820.0, 412.0), 220.0, act >= 4)
	_add_corridor_platform(Vector2(-560.0, 486.0), 190.0, false)

	# Zone 1 Vanguard (x ≈ -1640..-1440) + Zone 2 Gatekeepers (x ≈ -960..-740) tailored to each Act!
	match act:
		1:
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-1620.0, FLOOR_Y - 38.0), 0.55)
			_spawn_corridor_mob(VoidGrimoire.new(), Vector2(-1480.0, 386.0), 0.80)
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-940.0, FLOOR_Y - 38.0), 0.65)
			_spawn_corridor_mob(VoidGrimoire.new(), Vector2(-820.0, 380.0), 0.85)
		2:
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-1600.0, FLOOR_Y - 38.0), 0.60)
			_spawn_corridor_mob(PrayerPriest.new(), Vector2(-1480.0, 392.0), 0.85)
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-960.0, FLOOR_Y - 38.0), 0.68)
			_spawn_corridor_mob(PrayerPriest.new(), Vector2(-820.0, 388.0), 0.90)
		3:
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-1580.0, FLOOR_Y - 38.0), 0.62)
			_spawn_corridor_mob(EmberImp.new(), Vector2(-1440.0, FLOOR_Y - 52.0), 0.85)
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-940.0, FLOOR_Y - 38.0), 0.70)
			_spawn_corridor_mob(EmberImp.new(), Vector2(-810.0, FLOOR_Y - 52.0), 0.90)
		4:
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-1600.0, FLOOR_Y - 38.0), 0.65)
			_spawn_corridor_mob(VoidGrimoire.new(), Vector2(-1480.0, 386.0), 0.90)
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-960.0, FLOOR_Y - 38.0), 0.72)
			_spawn_corridor_mob(PrayerPriest.new(), Vector2(-820.0, 386.0), 0.95)
		_:
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-1600.0, FLOOR_Y - 38.0), 0.72)
			_spawn_corridor_mob(EmberImp.new(), Vector2(-1450.0, FLOOR_Y - 52.0), 0.95)
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-1020.0, FLOOR_Y - 38.0), 0.75)
			_spawn_corridor_mob(ArcaneSentinel.new(), Vector2(-820.0, 382.0), 0.65)


func _enter_campaign_boss_chamber() -> void:
	campaign_boss_locked = true
	_set_left_arena_wall_enabled(true)
	if _hud != null and _hud.has_method("set_campaign_progress"):
		_hud.set_campaign_progress(false, "", 1.0, 0, true)

	# Clean up any leftover corridor mobs behind the sealed Fog Gate
	for child in _entities_root.get_children():
		if child != _player and child is Node2D and (child as Node2D).global_position.x < 0.0:
			child.queue_free()

	CombatVfx.spawn_ring(Vector2(28.0, FLOOR_Y - 110.0), _target_biome_ray_col, 24.0, 190.0, 0.36, 7.0)
	CombatFeel.shake(8.0, 0.28)
	CombatFeel.chroma_pulse(0.014, 0.25)

	match campaign_act:
		1:
			_spawn_major_boss()
		2:
			_spawn_vaelk_boss()
		3:
			_spawn_ragg_boss()
		4:
			_spawn_twins_boss()
		_:
			_spawn_archon_boss()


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
		var summary := CombatStats.get_summary()
		var suffix := ""
		if CombatStats.practice_phase_jump_used:
			suffix = "  [阶段练习 · 不计纪录]"
		else:
			var rec_res := SaveManager.record_encounter_clear(_get_current_encounter_key(), summary)
			if campaign_act >= 1 and campaign_act <= 5:
				SaveManager.record_encounter_clear("campaign_act_%d" % campaign_act, summary)
			var tags := PackedStringArray()
			if bool(rec_res.get("is_new_best_grade", false)):
				tags.append("★新最佳评级")
			if bool(rec_res.get("is_new_best_time", false)):
				tags.append("★新速通纪录")
			if bool(rec_res.get("earned_no_hit_now", false)):
				tags.append("★无伤徽章解锁")
			suffix = ("  " + " ".join(tags)) if not tags.is_empty() else ""
		var can_next := (campaign_act >= 1 and campaign_act < 5)
		var title_win := ("%s · 通关!" % _get_act_title(campaign_act)) if campaign_act >= 1 else "试炼通过!"
		var sub_win := ("已击败 %s — 点击进入下一章或按 [N] 继续征途" % enemy.display_name) if can_next else ("已击败 %s — 点击下方按钮或按 R 重开 / Esc 返回" % enemy.display_name)
		_hud.show_banner(title_win + suffix, sub_win, can_next)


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
			var p_title := "PHASE %d  //  机制升级" % new_phase
			var p_sub := "高台浮空阵展开 · 压迫升级"
			var p_col := _target_biome_ray_col
			if _active_boss is VoidWeaverBoss:
				p_title = "PHASE 2  //  虚空裂隙降临"
				p_sub = "浮空高台升起 · 拦截高台虚空魔典与腐化地板!"
				p_col = Color(0.76, 0.42, 1.0)
			elif _active_boss is FlamecallerRaggBoss:
				p_title = "PHASE 2  //  炼狱熔核觉醒"
				p_sub = "紫条火灵降临 · 拉断灼热锁链并震荡击晕火灵!"
				p_col = Color(1.0, 0.46, 0.16)
			elif _active_boss is InquisitorVaelkBoss:
				if new_phase == 2:
					p_title = "PHASE 2  //  圣殿双控试炼"
					p_sub = "祈祷祭司登场 · 踢断祭司治疗 + 击晕瓦尔克紫条!"
					p_col = Color(1.0, 0.84, 0.30)
				else:
					p_title = "PHASE 3  //  终末裁决降临"
					p_sub = "施法加速 +20% · 双重圣枪冲锋 + 终末祷言极限断法!"
					p_col = Color(1.0, 0.30, 0.42)
			elif _active_boss is TwinArcanistsBoss:
				p_title = "PHASE 2  //  日月共振 · 双重交响"
				p_sub = "索尔青金踢断 + 露娜紫条击晕同步联动!"
				p_col = Color(0.96, 0.62, 1.0)
			elif _active_boss is ArchonSingularityBoss:
				if new_phase == 2:
					p_title = "PHASE 2  //  律法奇点联动"
					p_sub = "踩圈符文塔 + 双奥术镜像同步展开!"
					p_col = Color(0.42, 0.84, 1.0)
				else:
					p_title = "PHASE 3  //  时空奇点坍缩"
					p_sub = "软狂暴倒计时启动 · 全力破防斩杀审判长!"
					p_col = Color(1.0, 0.28, 0.46)

			CombatVfx.spawn_boss_phase_burst(_active_boss.global_position, p_col)
			CombatFeel.screen_flash(Color(p_col.r, p_col.g, p_col.b, 0.22), 0.26)
			if _hud != null and _hud.has_method("show_cinematic_ribbon"):
				_hud.show_cinematic_ribbon(p_title, p_sub, p_col, 1.85)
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


func _get_active_bg_texture() -> Texture2D:
	match _biome_kind:
		&"vaelk":
			return TEX_BG_ACT2
		&"ragg":
			return TEX_BG_ACT3
		&"twins":
			return TEX_BG_ACT4
		&"archon":
			return TEX_BG_ACT5
		_:
			return TEX_ARENA_BG


func _get_active_fg_texture() -> Texture2D:
	match _biome_kind:
		&"ragg":
			return TEX_FG_FOUNDRY
		&"twins":
			return TEX_FG_OBSERVATORY
		&"archon":
			return TEX_FG_SINGULARITY
		_:
			return TEX_FG_CATHEDRAL


func _build_lighting_rig() -> void:
	_canvas_mod = CanvasModulate.new()
	_canvas_mod.name = "BiomeAmbientModulate"
	_canvas_mod.color = Color(0.86, 0.89, 0.96)
	add_child(_canvas_mod)

	var rad_tex := NormalMapUtil.get_radial_light_texture()
	_biome_key_light = PointLight2D.new()
	_biome_key_light.name = "BiomeKeyLight"
	_biome_key_light.texture = rad_tex
	_biome_key_light.texture_scale = 9.5
	_biome_key_light.energy = 0.55
	_biome_key_light.height = 140.0
	_biome_key_light.position = Vector2(640.0, 260.0)
	add_child(_biome_key_light)

	_biome_accent_light = PointLight2D.new()
	_biome_accent_light.name = "BiomeAccentLight"
	_biome_accent_light.texture = rad_tex
	_biome_accent_light.texture_scale = 7.5
	_biome_accent_light.energy = 0.42
	_biome_accent_light.height = 110.0
	_biome_accent_light.position = Vector2(640.0, 610.0)
	add_child(_biome_accent_light)

	_shrine_light = PointLight2D.new()
	_shrine_light.name = "HealingShrineLight"
	_shrine_light.texture = rad_tex
	_shrine_light.texture_scale = 4.6
	_shrine_light.energy = 0.0
	_shrine_light.height = 64.0
	_shrine_light.color = Color(0.28, 1.0, 0.72)
	_shrine_light.position = Vector2(SHRINE_X, FLOOR_Y - 82.0)
	add_child(_shrine_light)

	_fog_gate_light = PointLight2D.new()
	_fog_gate_light.name = "BossFogGateLight"
	_fog_gate_light.texture = rad_tex
	_fog_gate_light.texture_scale = 5.6
	_fog_gate_light.energy = 0.0
	_fog_gate_light.height = 84.0
	_fog_gate_light.color = Color(0.76, 0.36, 1.0)
	_fog_gate_light.position = Vector2(FOG_GATE_X, FLOOR_Y - 120.0)
	add_child(_fog_gate_light)


func _tick_lighting_rig() -> void:
	if _canvas_mod == null:
		return
	var pulse := 0.5 + 0.5 * sin(_env_time * 2.6)
	match _biome_kind:
		&"vaelk":
			_canvas_mod.color = Color(0.89, 0.84, 0.82)
			_biome_key_light.color = Color(1.0, 0.76, 0.36)
			_biome_accent_light.color = Color(1.0, 0.38, 0.22)
		&"ragg":
			_canvas_mod.color = Color(0.90, 0.82, 0.78)
			_biome_key_light.color = Color(1.0, 0.56, 0.22)
			_biome_accent_light.color = Color(1.0, 0.32, 0.08)
		&"twins":
			_canvas_mod.color = Color(0.85, 0.87, 0.96)
			_biome_key_light.color = Color(1.0, 0.88, 0.48)
			_biome_accent_light.color = Color(0.42, 0.84, 1.0)
		&"archon":
			_canvas_mod.color = Color(0.82, 0.86, 0.96)
			_biome_key_light.color = Color(0.32, 0.92, 1.0)
			_biome_accent_light.color = Color(0.74, 0.42, 1.0)
		_:
			_canvas_mod.color = Color(0.85, 0.86, 0.96)
			_biome_key_light.color = Color(0.64, 0.46, 1.0)
			_biome_accent_light.color = Color(0.36, 0.84, 1.0)

	_biome_key_light.position = Vector2(_camera_world_x, 250.0)
	_biome_key_light.energy = 0.54 + 0.10 * pulse + 0.14 * _phase_intensity
	_biome_accent_light.position = Vector2(_camera_world_x, 608.0)
	_biome_accent_light.energy = (0.48 if _biome_kind == &"ragg" else 0.34) + 0.08 * pulse

	if _shrine_light != null:
		_shrine_light.energy = (0.95 + 0.22 * sin(_env_time * 3.4)) if (campaign_act > 0 and not _shrine_used) else (0.28 if campaign_act > 0 else 0.0)
	if _fog_gate_light != null:
		_fog_gate_light.energy = (1.05 + 0.25 * sin(_env_time * 4.2)) if (campaign_act > 0 and not campaign_boss_locked) else 0.0


func _build_fg_parallax_layer() -> void:
	_fg_parallax_node = Node2D.new()
	_fg_parallax_node.name = "ParallaxForeground3D"
	_fg_parallax_node.z_index = 46
	_fg_parallax_node.light_mask = 0
	_fg_parallax_node.draw.connect(_on_fg_parallax_draw)
	add_child(_fg_parallax_node)


func _on_fg_parallax_draw() -> void:
	if _fg_parallax_node == null:
		return
	var fg_tex := _get_active_fg_texture()
	if fg_tex == null:
		return
	# True 2.5D foreground parallax: sweeps 1.24x faster than camera across scrolling corridor & subtle framing shift in Boss rooms!
	var cam_dx := (_camera_world_x - ARENA_W * 0.5) + _camera_focus_offset.x * 2.2
	var fg_shift := -cam_dx * 0.24
	var tile_w := ARENA_W
	var alpha := 0.86 if (campaign_act > 0 and not campaign_boss_locked) else 0.74
	var tint := Color(1.0, 1.0, 1.0, alpha)

	# Anchor seamless 1280px tiles around active camera center so left/right framing pillars sweep smoothly past!
	var center_tile := floorf((_camera_world_x - fg_shift) / tile_w)
	var src_h := 720.0 if _biome_kind == &"archon" else 656.0
	var src_rect := Rect2(0.0, 0.0, 1280.0, src_h)
	for offset_i in range(-1, 2):
		var tx := (center_tile + float(offset_i)) * tile_w + fg_shift
		_fg_parallax_node.draw_texture_rect_region(fg_tex, Rect2(tx, 0.0, tile_w, ARENA_H), src_rect, tint)


func _draw() -> void:
	var bg_tex := _get_active_bg_texture()
	# 1. Bespoke Painterly Biome Backdrop — 0.84x parallax depth across Scrolling Campaign Corridor (-2560..1280)
	if campaign_act > 0:
		var bg_par_x := (_camera_world_x - ARENA_W * 0.5) * 0.16
		draw_set_transform(Vector2(bg_par_x, 0.0), 0.0, Vector2.ONE)
		draw_texture_rect(bg_tex, Rect2(-2560.0, 0.0, ARENA_W, ARENA_H), false)
		draw_set_transform(Vector2(bg_par_x, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(bg_tex, Rect2(0.0, 0.0, ARENA_W, ARENA_H), false)
		draw_set_transform(Vector2(bg_par_x, 0.0), 0.0, Vector2.ONE)
		draw_texture_rect(bg_tex, Rect2(0.0, 0.0, ARENA_W, ARENA_H), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(bg_tex, Rect2(0.0, 0.0, ARENA_W, ARENA_H), false)

	# 2. Subtle Living Animated Atmosphere per Biome (enhances painted backgrounds without vector clutter)
	_draw_boss_stage_props()

	# 3. Soft Atmospheric Volumetric Glow & Floor Mist across active span
	var ray_pulse := 0.72 + 0.28 * sin(_env_time * 1.55)
	var rc := _biome_ray_col
	var span_left := CORRIDOR_LEFT_X if campaign_act > 0 else 32.0
	var span_w := (ARENA_W - 32.0) - span_left
	draw_rect(Rect2(span_left, FLOOR_Y - 36.0, span_w, 36.0), Color(rc.r * 0.40, rc.g * 0.40, rc.b * 0.48, 0.11 + 0.04 * _phase_intensity))

	if _biome_kind == &"void" or _biome_kind == &"default":
		var ray_a := (0.042 + 0.024 * _phase_intensity) * ray_pulse
		var ray_polys := [
			PackedVector2Array([Vector2(540.0, 220.0), Vector2(635.0, 220.0), Vector2(440.0, FLOOR_Y), Vector2(265.0, FLOOR_Y)]),
			PackedVector2Array([Vector2(645.0, 220.0), Vector2(740.0, 220.0), Vector2(1015.0, FLOOR_Y), Vector2(840.0, FLOOR_Y)]),
		]
		for poly: PackedVector2Array in ray_polys:
			draw_colored_polygon(poly, Color(rc.r, rc.g, rc.b, ray_a))

	# 4. Campaign Corridor Landmarks: Normal-Mapped Carved Platforms, Healing Shrine & 3D Animated Boss Fog Gate!
	if campaign_act > 0:
		for pv: Dictionary in _corridor_plat_visuals:
			var pc: Vector2 = pv["center"]
			var pw: float = float(pv["width"])
			var is_p2: bool = bool(pv["p2"])
			_draw_platform_visual(pc, Vector2(pw, 76.0), _lit_plat_p2 if is_p2 else _lit_plat_mid, Color(0.84, 0.44, 1.0) if is_p2 else _biome_floor_col)

		# Sanctum Healing Crystal Fountain Shrine (x = SHRINE_X)
		var sh_glow := 0.65 + 0.35 * sin(_env_time * 3.2)
		var sh_col := Color(0.32, 0.96, 0.72) if not _shrine_used else Color(0.38, 0.56, 0.68)
		for gi in range(3):
			draw_circle(Vector2(SHRINE_X, FLOOR_Y - 92.0), (84.0 - float(gi) * 20.0) * sh_glow, Color(sh_col.r, sh_col.g, sh_col.b, 0.045 * float(gi + 1) if not _shrine_used else 0.015))
		draw_texture_rect(_lit_shrine if _lit_shrine != null else TEX_HEALING_SHRINE, Rect2(SHRINE_X - 58.0, FLOOR_Y - 156.0, 116.0, 158.0), false, Color.WHITE if not _shrine_used else Color(0.65, 0.72, 0.80, 0.85))
		var font := ThemeDB.fallback_font
		if font != null:
			var sh_lbl := "★ 圣殿回血泉（靠近恢复全满）" if not _shrine_used else "圣殿泉水已祝福 ✓"
			draw_string(font, Vector2(SHRINE_X - 110.0, FLOOR_Y - 166.0), sh_lbl, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 11.5, sh_col)

		# Towering Gothic Boss Fog Gate Archway (x = FOG_GATE_X) + Live Blender 3D Swirling Dimensional Portal!
		var gate_pulse := 0.6 + 0.4 * sin(_env_time * 4.2)
		for gi in range(3):
			draw_circle(Vector2(FOG_GATE_X, FLOOR_Y - 125.0), 118.0 - float(gi) * 26.0, Color(rc.r, rc.g, rc.b, 0.04 * gate_pulse * float(gi + 1)))
		draw_texture_rect(_lit_boss_gate if _lit_boss_gate != null else TEX_BOSS_GATE, Rect2(FOG_GATE_X - 96.0, FLOOR_Y - 266.0, 192.0, 268.0), false)
		# Animated 12-frame Blender 3D Fog Portal inside the Gothic archway
		var p_idx := int(_env_time * 12.0) % 12
		var p_fw := float(TEX_VFX_FOG_PORTAL.get_width()) / 12.0
		var p_fh := float(TEX_VFX_FOG_PORTAL.get_height())
		var p_src := Rect2(float(p_idx) * p_fw, 0.0, p_fw, p_fh)
		draw_texture_rect_region(TEX_VFX_FOG_PORTAL, Rect2(FOG_GATE_X - 58.0, FLOOR_Y - 194.0, 116.0, 184.0), p_src, Color(0.92, 0.74, 1.0, 0.72))
		if font != null and not campaign_boss_locked:
			draw_string(font, Vector2(FOG_GATE_X - 110.0, FLOOR_Y - 278.0), "◆ Boss 雾门 · 穿越开战 →", HORIZONTAL_ALIGNMENT_CENTER, 220.0, 12.5, Color(1.0, 0.90, 0.42))

		# Subtle forward guidance chevrons along corridor floor
		if not campaign_boss_locked:
			for gx: float in [-1860.0, -1240.0, -640.0]:
				var ga := 0.35 + 0.35 * sin(_env_time * 4.0 + gx * 0.01)
				draw_polyline(PackedVector2Array([Vector2(gx - 8.0, FLOOR_Y - 42.0), Vector2(gx + 6.0, FLOOR_Y - 32.0), Vector2(gx - 8.0, FLOOR_Y - 22.0)]), Color(1.0, 0.88, 0.38, ga), 2.5)
				draw_polyline(PackedVector2Array([Vector2(gx + 4.0, FLOOR_Y - 42.0), Vector2(gx + 18.0, FLOOR_Y - 32.0), Vector2(gx + 4.0, FLOOR_Y - 22.0)]), Color(1.0, 0.88, 0.38, ga * 0.7), 2.2)

	# 5. Drifting luminous mana motes & embers tinted by Boss Biome (wraps across camera view)
	for mote: Dictionary in _ambient_motes:
		var mp: Vector2 = mote["pos"]
		var draw_x := mp.x + (_camera_world_x - ARENA_W * 0.5)
		var mr: float = mote["r"]
		var mc: Color = Color(1.0, 0.86, 0.44) if bool(mote.get("gold", false)) else _biome_ray_col.lightened(0.2)
		var tw := 0.45 + 0.55 * sin(_env_time * 3.0 + float(mote["phase"]))
		draw_circle(Vector2(draw_x, mp.y), mr * 2.4, Color(mc.r, mc.g, mc.b, 0.15 * tw))
		draw_circle(Vector2(draw_x, mp.y), mr, Color(mc.r, mc.g, mc.b, 0.72 * tw))

	# 6. Outer Boundary Framing
	if campaign_act == 0 or campaign_boss_locked:
		draw_rect(Rect2(0.0, 0.0, 28.0, ARENA_H), Color(0.03, 0.04, 0.08, 0.86))
		draw_line(Vector2(28.0, 0.0), Vector2(28.0, FLOOR_Y), Color(_biome_floor_col.r, _biome_floor_col.g, _biome_floor_col.b, 0.48), 2.0)
	else:
		draw_rect(Rect2(CORRIDOR_LEFT_X - 28.0, 0.0, 28.0, ARENA_H), Color(0.03, 0.04, 0.08, 0.88))
	draw_rect(Rect2(ARENA_W - 28.0, 0.0, 28.0, ARENA_H), Color(0.03, 0.04, 0.08, 0.86))
	draw_line(Vector2(ARENA_W - 28.0, 0.0), Vector2(ARENA_W - 28.0, FLOOR_Y), Color(_biome_floor_col.r, _biome_floor_col.g, _biome_floor_col.b, 0.48), 2.0)

	# 7. Crisp luminous combat deck accent line
	draw_line(Vector2(span_left, FLOOR_Y), Vector2(ARENA_W - 28.0, FLOOR_Y), Color(_biome_floor_col.r, _biome_floor_col.g, _biome_floor_col.b, 0.58), 2.0)

	# 8. Sculpted normal-mapped hovering mid one-way platform inside Boss Chamber
	_draw_platform_visual(Vector2(640.0, 505.0), Vector2(248.0, 76.0), _lit_plat_mid if _lit_plat_mid != null else TEX_PLAT_MID, _biome_floor_col)

	# 9. Phase 2 glowing floating platforms inside Boss Chamber
	if _p2_platforms_active:
		_draw_platform_visual(Vector2(310.0, 448.0), Vector2(236.0, 76.0), _lit_plat_p2 if _lit_plat_p2 != null else TEX_PLAT_P2, Color(0.84, 0.44, 1.0))
		_draw_platform_visual(Vector2(970.0, 448.0), Vector2(236.0, 76.0), _lit_plat_p2 if _lit_plat_p2 != null else TEX_PLAT_P2, Color(0.84, 0.44, 1.0))


func _draw_boss_stage_props() -> void:
	var pulse := 0.5 + 0.5 * sin(_env_time * 2.4)
	match _biome_kind:
		&"void":
			for rx: float in [235.0, 1045.0]:
				var c := Vector2(rx, 248.0 + sin(_env_time * 1.6 + rx) * 7.0)
				for ring_i in range(3):
					var rr := 58.0 - float(ring_i) * 14.0
					draw_circle(c, rr, Color(0.54, 0.14, 0.92, (0.04 + 0.02 * pulse) * float(ring_i + 1)))
				draw_set_transform(c, 0.0, Vector2(0.46, 1.0))
				draw_circle(Vector2.ZERO, 44.0, Color(0.03, 0.01, 0.08, 0.78))
				draw_arc(Vector2.ZERO, 46.0, _env_time * 0.9, _env_time * 0.9 + PI * 1.6, 28, Color(0.84, 0.42, 1.0, 0.58), 2.6)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				var crack := PackedVector2Array([
					c + Vector2(0.0, -40.0), c + Vector2(-4.0, -14.0),
					c + Vector2(4.0, 6.0), c + Vector2(-3.0, 24.0), c + Vector2(0.0, 40.0),
				])
				draw_polyline(crack, Color(0.95, 0.80, 1.0, 0.78), 2.4, true)
		&"ragg":
			var lava_a := 0.22 + 0.16 * pulse + 0.14 * _phase_intensity
			draw_rect(Rect2(200.0, FLOOR_Y + 4.0, 880.0, 16.0), Color(1.0, 0.42, 0.10, lava_a * 0.35))
		&"archon":
			# Live 12-frame Blender 3D Gravitational Accretion Vortex spinning behind the Singularity Apex!
			var center := Vector2(640.0, 290.0)
			var s_idx := int(_env_time * 10.0 * (1.0 + _phase_intensity * 0.6)) % 12
			var s_fw := float(TEX_VFX_SINGULARITY.get_width()) / 12.0
			var s_fh := float(TEX_VFX_SINGULARITY.get_height())
			var s_src := Rect2(float(s_idx) * s_fw, 0.0, s_fw, s_fh)
			var sz := 360.0 + 36.0 * _phase_intensity
			draw_texture_rect_region(TEX_VFX_SINGULARITY, Rect2(center - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), s_src, Color(0.82, 0.95, 1.0, 0.62 + 0.14 * pulse))


func _draw_platform_visual(center: Vector2, draw_size: Vector2, tex: Texture2D, glow_col: Color) -> void:
	var hover := sin(_env_time * 2.6 + center.x * 0.01) * 2.0
	var rect := Rect2(Vector2(center.x - draw_size.x * 0.5, center.y - 11.0 + hover), draw_size)
	draw_circle(Vector2(center.x, center.y + 22.0 + hover), 44.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.13))
	draw_texture_rect(tex, rect, false)

