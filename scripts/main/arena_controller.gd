class_name ArenaController
extends Node2D

enum EncounterMode { ELITE_ONLY, BOSS_ONLY, GAUNTLET, VAELK_ONLY, RAGG_ONLY, TRAINING_ROOM, TWINS_ONLY, TUTORIAL, ARCHON_ONLY }

const FLOOR_Y := 638.0
const ARENA_W := 1280.0
const ARENA_H := 720.0
const TEX_ARENA_BG := preload("res://assets/backgrounds/sanctum_arena_bg.jpg")
const TEX_PLAT_MID := preload("res://assets/env/platform_mid.png")
const TEX_PLAT_P2 := preload("res://assets/env/platform_p2.png")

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

var _current_mode: EncounterMode = EncounterMode.GAUNTLET
var _gauntlet_stage: int = 0
var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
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

	_hud = CombatHUD.new()
	_hud.name = "CombatHUD"
	add_child(_hud)
	_hud.bind_player(_player)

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
	if _ambient_motes.is_empty():
		for i in range(32):
			_ambient_motes.append({
				"pos": Vector2(randf_range(50.0, ARENA_W - 50.0), randf_range(40.0, FLOOR_Y - 12.0)),
				"vy": randf_range(-22.0, -8.0),
				"drift": randf_range(0.5, 1.8),
				"phase": randf_range(0.0, TAU),
				"r": randf_range(1.4, 3.2),
				"col": Color(0.36, 0.88, 1.0) if (i % 3 != 0) else Color(1.0, 0.84, 0.42),
			})
	for mote: Dictionary in _ambient_motes:
		var p: Vector2 = mote["pos"]
		p.y += float(mote["vy"]) * delta
		p.x += sin(_env_time * float(mote["drift"]) + float(mote["phase"])) * 10.0 * delta
		if p.y < 24.0:
			p.y = FLOOR_Y - 8.0
			p.x = randf_range(50.0, ARENA_W - 50.0)
		mote["pos"] = p
	queue_redraw()

	if _shake_timer > 0.0:
		_shake_timer -= delta
		var mag := _shake_intensity * maxf(0.0, _shake_timer / 0.25)
		_camera.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		_camera.offset = Vector2.ZERO

	if _zoom_punch_timer > 0.0:
		_zoom_punch_timer = maxf(0.0, _zoom_punch_timer - delta)
		var t := clampf(_zoom_punch_timer / maxf(0.01, _zoom_punch_duration), 0.0, 1.0)
		var z := 1.0 + _zoom_punch_extra * (t * t)
		_camera.zoom = Vector2(z, z)
	else:
		_camera.zoom = Vector2.ONE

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
	CombatFeel.spawn_text(Vector2(640.0, 260.0), "精英战：踢断青金条，击晕破紫条!", Color(0.45, 0.94, 1.0), 1.35)


func _spawn_major_boss() -> void:
	var boss := VoidWeaverBoss.new()
	boss.global_position = Vector2(1010.0, FLOOR_Y - 46.0)
	_entities_root.add_child(boss)
	boss.defeated.connect(_on_enemy_defeated)
	CombatFeel.spawn_text(Vector2(640.0, 260.0), "Boss 1：虚空织法者·艾尔德", Color(0.86, 0.52, 1.0), 1.45)


func _spawn_vaelk_boss() -> void:
	_set_pillars_enabled(true)
	var vaelk := InquisitorVaelkBoss.new()
	vaelk.global_position = Vector2(960.0, FLOOR_Y - 46.0)
	_entities_root.add_child(vaelk)
	vaelk.defeated.connect(_on_enemy_defeated)
	CombatFeel.spawn_text(Vector2(640.0, 260.0), "Boss 2：大裁判官·瓦尔克（引冲锋撞立柱!）", Color(1.0, 0.86, 0.35), 1.45)


func _spawn_ragg_boss() -> void:
	_set_pillars_enabled(false)
	var ragg := FlamecallerRaggBoss.new()
	ragg.global_position = Vector2(980.0, FLOOR_Y - 46.0)
	_entities_root.add_child(ragg)
	ragg.defeated.connect(_on_enemy_defeated)
	CombatFeel.spawn_text(Vector2(640.0, 260.0), "Boss 3：炎魔唤法者·拉格（拉断连线 + 踢新星!）", Color(1.0, 0.46, 0.18), 1.45)


func _spawn_twins_boss() -> void:
	_set_pillars_enabled(false)
	var twins := TwinArcanistsBoss.new()
	twins.global_position = Vector2(1020.0, FLOOR_Y - 44.0)
	_entities_root.add_child(twins)
	twins.defeated.connect(_on_enemy_defeated)
	CombatFeel.spawn_text(Vector2(640.0, 260.0), "Boss 4：双子魔导·索尔 & 露娜（共享血池双线断法!）", Color(0.95, 0.60, 1.0), 1.45)


func _spawn_archon_boss() -> void:
	_set_pillars_enabled(false)
	var archon := ArchonSingularityBoss.new()
	archon.global_position = Vector2(1030.0, FLOOR_Y - 48.0)
	_entities_root.add_child(archon)
	archon.defeated.connect(_on_enemy_defeated)
	CombatFeel.spawn_text(Vector2(640.0, 260.0), "Boss 5：大断法审判长·奥术奇点（镜像 + 光墙 + P3 狂暴!）", Color(0.45, 0.94, 1.0), 1.45)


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


func _on_arena_phase_changed(new_phase: int) -> void:
	if new_phase >= 2:
		_set_p2_platforms_enabled(true)


func _on_player_died() -> void:
	_hud.show_banner("你已阵亡", "按 R 重开 / Tab 切难度（观察红条躲避、冲锋踢青金条、击晕断紫条）")


func _on_floating_text_requested(world_pos: Vector2, text: String, color: Color, scale_mult: float) -> void:
	var ft := FloatingText.new()
	ft.setup(world_pos, text, color, scale_mult)
	add_child(ft)


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	if not SaveManager.is_screen_shake_enabled():
		return
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_timer = maxf(_shake_timer, duration)


func _draw() -> void:
	# High-craft Gothic-Arcane Sanctum Cathedral backdrop aligned to FLOOR_Y
	draw_texture_rect(TEX_ARENA_BG, Rect2(0.0, 0.0, ARENA_W, ARENA_H), false)

	# Subtle breathing arcane aura over the distant stained-glass rose window
	var rose_pulse := 0.5 + 0.5 * sin(_env_time * 1.4)
	draw_circle(Vector2(640.0, 325.0), 145.0, Color(0.24, 0.72, 1.0, 0.04 + 0.03 * rose_pulse))

	# Soft atmospheric ground mist right above the carved stone floor
	draw_rect(Rect2(36.0, FLOOR_Y - 34.0, ARENA_W - 72.0, 34.0), Color(0.14, 0.22, 0.38, 0.14))

	# Drifting luminous mana motes & embers
	for mote: Dictionary in _ambient_motes:
		var mp: Vector2 = mote["pos"]
		var mr: float = mote["r"]
		var mc: Color = mote["col"]
		var tw := 0.45 + 0.55 * sin(_env_time * 3.0 + float(mote["phase"]))
		draw_circle(mp, mr * 2.2, Color(mc.r, mc.g, mc.b, 0.14 * tw))
		draw_circle(mp, mr, Color(mc.r, mc.g, mc.b, 0.65 * tw))

	# Subtle dark obsidian arena edge framing (leaves cathedral architecture visible)
	draw_rect(Rect2(0.0, 0.0, 32.0, ARENA_H), Color(0.04, 0.05, 0.09, 0.86))
	draw_line(Vector2(32.0, 0.0), Vector2(32.0, FLOOR_Y), Color(0.32, 0.48, 0.72, 0.45), 2.0)
	draw_rect(Rect2(ARENA_W - 32.0, 0.0, 32.0, ARENA_H), Color(0.04, 0.05, 0.09, 0.86))
	draw_line(Vector2(ARENA_W - 32.0, 0.0), Vector2(ARENA_W - 32.0, FLOOR_Y), Color(0.32, 0.48, 0.72, 0.45), 2.0)

	# Crisp luminous combat floor contact line on top of painted stone deck
	draw_line(Vector2(32.0, FLOOR_Y), Vector2(ARENA_W - 32.0, FLOOR_Y), Color(0.36, 0.72, 0.96, 0.55), 2.0)

	# Sculpted hovering mid one-way platform
	_draw_platform_visual(Vector2(640.0, 505.0), Vector2(240.0, 68.0), TEX_PLAT_MID, Color(0.28, 0.82, 1.0))

	# Phase 2 glowing violet floating platforms
	if _p2_platforms_active:
		_draw_platform_visual(Vector2(310.0, 448.0), Vector2(230.0, 68.0), TEX_PLAT_P2, Color(0.82, 0.42, 1.0))
		_draw_platform_visual(Vector2(970.0, 448.0), Vector2(230.0, 68.0), TEX_PLAT_P2, Color(0.82, 0.42, 1.0))


func _draw_platform_visual(center: Vector2, draw_size: Vector2, tex: Texture2D, glow_col: Color) -> void:
	var hover := sin(_env_time * 2.6 + center.x * 0.01) * 2.0
	var rect := Rect2(Vector2(center.x - draw_size.x * 0.5, center.y - 17.0 + hover), draw_size)
	# Subtle light cone beneath floating rune platform
	draw_circle(Vector2(center.x, center.y + 18.0 + hover), 42.0, Color(glow_col.r, glow_col.g, glow_col.b, 0.12))
	draw_texture_rect(tex, rect, false)
