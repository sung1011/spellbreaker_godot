class_name MainMenuController
extends Control
## Data-driven Boss Rush Trial Hall Lobby loading EncounterConfig .tres files,
## displaying SaveManager badge walls, Mythic mechanic previews, and 3x2 card layout.

const ENCOUNTER_PATHS: Array[String] = [
	"res://data/encounters/01_elite.tres",
	"res://data/encounters/02_void_weaver.tres",
	"res://data/encounters/03_vaelk.tres",
	"res://data/encounters/04_ragg.tres",
	"res://data/encounters/05_twins.tres",
	"res://data/encounters/06_gauntlet.tres",
]

var encounters: Array[EncounterConfig] = []
var selected_encounter_idx: int = 5
var _diff_rects: Array[Rect2] = []
var _talent_rects: Array[Rect2] = []
var _card_rects: Array[Rect2] = []
var _tutorial_btn_rect: Rect2 = Rect2(56.0, 622.0, 356.0, 52.0)
var _start_btn_rect: Rect2 = Rect2(436.0, 622.0, 490.0, 52.0)
var _training_btn_rect: Rect2 = Rect2(950.0, 622.0, 274.0, 52.0)
var _fullscreen_btn_rect: Rect2 = Rect2(1118.0, 64.0, 106.0, 30.0)
var _pulse: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_encounter_configs()
	_compute_layout()
	BgmSynth.set_intensity(0)
	queue_redraw()


func _load_encounter_configs() -> void:
	encounters.clear()
	for path: String in ENCOUNTER_PATHS:
		var res := load(path) as EncounterConfig
		if res != null:
			encounters.append(res)
	selected_encounter_idx = clampi(selected_encounter_idx, 0, maxi(0, encounters.size() - 1))


func _compute_layout() -> void:
	_diff_rects.clear()
	for i in range(3):
		_diff_rects.append(Rect2(56.0 + float(i) * 196.0, 126.0, 184.0, 50.0))

	_talent_rects.clear()
	for i in range(3):
		_talent_rects.append(Rect2(666.0 + float(i) * 192.0, 126.0, 182.0, 50.0))

	_card_rects.clear()
	# Clean symmetric 3x2 grid for all 6 Boss Rush encounters
	for i in range(6):
		var col_idx := i % 3
		var row_idx := i / 3
		_card_rects.append(Rect2(56.0 + float(col_idx) * 396.0, 210.0 + float(row_idx) * 198.0, 376.0, 182.0))


func _process(delta: float) -> void:
	_pulse += delta * 4.0
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if encounters.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.physical_keycode == KEY_F11:
			_toggle_fullscreen()
			return
		if kev.physical_keycode == KEY_LEFT or kev.physical_keycode == KEY_A:
			selected_encounter_idx = posmod(selected_encounter_idx - 1, encounters.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_RIGHT or kev.physical_keycode == KEY_D:
			selected_encounter_idx = posmod(selected_encounter_idx + 1, encounters.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_UP or kev.physical_keycode == KEY_W:
			selected_encounter_idx = posmod(selected_encounter_idx - 3, encounters.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_DOWN or kev.physical_keycode == KEY_S:
			selected_encounter_idx = posmod(selected_encounter_idx + 3, encounters.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_TAB:
			_select_difficulty(CombatStats.cycle_difficulty())
		elif kev.physical_keycode == KEY_B:
			_select_talent(CombatStats.cycle_talent())
		elif kev.physical_keycode == KEY_M:
			SaveManager.set_setting("bgm_muted", not BgmSynth.muted)
		elif kev.physical_keycode == KEY_T:
			launch_tutorial()
		elif kev.physical_keycode == KEY_0:
			launch_training_room()
		elif kev.physical_keycode == KEY_ENTER or kev.physical_keycode == KEY_KP_ENTER or kev.physical_keycode == KEY_SPACE:
			launch_selected_trial()
		elif kev.physical_keycode >= KEY_1 and kev.physical_keycode <= KEY_6:
			var idx := kev.physical_keycode - KEY_1
			if idx < encounters.size():
				selected_encounter_idx = idx
				launch_selected_trial()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mpos := (event as InputEventMouseButton).position
		_handle_click(mpos, (event as InputEventMouseButton).double_click)


func _handle_click(pos: Vector2, is_double: bool) -> void:
	if _fullscreen_btn_rect.has_point(pos):
		_toggle_fullscreen()
		return
	for i in range(_diff_rects.size()):
		if _diff_rects[i].has_point(pos):
			_select_difficulty(i)
			return
	for i in range(_talent_rects.size()):
		if _talent_rects[i].has_point(pos):
			_select_talent(i)
			return
	for i in range(mini(_card_rects.size(), encounters.size())):
		if _card_rects[i].has_point(pos):
			var already_selected := (selected_encounter_idx == i)
			selected_encounter_idx = i
			SfxSynth.play(&"hit", 0.04, -3.0)
			if is_double or already_selected:
				launch_selected_trial()
			return
	if _tutorial_btn_rect.has_point(pos):
		launch_tutorial()
		return
	if _training_btn_rect.has_point(pos):
		launch_training_room()
		return
	if _start_btn_rect.has_point(pos):
		launch_selected_trial()


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _select_difficulty(tier: int) -> void:
	CombatStats.set_difficulty(tier)
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"kick", 0.04, -3.0)


func _select_talent(spec: int) -> void:
	CombatStats.set_talent(spec)
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"charge", 0.04, -3.0)


func launch_tutorial() -> void:
	CombatStats.pending_encounter_mode = ArenaController.EncounterMode.TUTORIAL
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"interrupt", 0.03, 0.5)
	get_tree().change_scene_to_file("res://scenes/main/arena.tscn")


func launch_training_room() -> void:
	CombatStats.pending_encounter_mode = ArenaController.EncounterMode.TRAINING_ROOM
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"charge", 0.03, 1.0)
	get_tree().change_scene_to_file("res://scenes/main/arena.tscn")


func launch_selected_trial() -> void:
	if encounters.is_empty():
		return
	var cfg: EncounterConfig = encounters[selected_encounter_idx]
	CombatStats.pending_encounter_mode = cfg.mode_id
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"interrupt", 0.03, 1.0)
	get_tree().change_scene_to_file("res://scenes/main/arena.tscn")


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return

	# Dark Sanctum background grid
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.052, 0.068, 0.115))
	var grid_col := Color(0.11, 0.16, 0.26, 0.35)
	for x in range(64, 1280, 64):
		draw_line(Vector2(float(x), 0.0), Vector2(float(x), 720.0), grid_col, 1.0)
	for y in range(64, 720, 64):
		draw_line(Vector2(0.0, float(y)), Vector2(1280.0, float(y)), grid_col, 1.0)

	# Header Title & Telemetry
	draw_string(font, Vector2(56.0, 56.0), "PROJECT SPELLBREAKER  //  断法者", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1.0, 0.88, 0.32))
	draw_string(font, Vector2(56.0, 82.0), "2D 横版跑轰 × MMO 团本机制试炼场  |  无接触掉血 · 三色读条 · 压哨断法 · 多层充能", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.66, 0.78, 0.94))
	draw_string(font, Vector2(920.0, 52.0), "累计通关: %d 次" % SaveManager.get_total_clears(), HORIZONTAL_ALIGNMENT_RIGHT, 304.0, 15, Color(0.38, 0.94, 0.72))

	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	draw_rect(_fullscreen_btn_rect, Color(0.10, 0.14, 0.24, 0.92))
	draw_rect(_fullscreen_btn_rect, Color(0.45, 0.86, 1.0, 0.85), false, 1.5)
	draw_string(font, _fullscreen_btn_rect.position + Vector2(0.0, 20.0), "退出全屏" if is_fs else "全屏 [F11]", HORIZONTAL_ALIGNMENT_CENTER, _fullscreen_btn_rect.size.x, 11.5, Color(0.75, 0.94, 1.0))

	if not CombatFeel.web_audio_unlocked:
		var pill := Rect2(742.0, 64.0, 360.0, 30.0)
		draw_rect(pill, Color(0.12, 0.10, 0.04, 0.92))
		draw_rect(pill, Color(1.0, 0.86, 0.30, 0.9), false, 1.5)
		draw_string(font, pill.position + Vector2(0.0, 20.0), "点击画面或按任意键激活网页音效", HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 11.5, Color(1.0, 0.92, 0.48))

	draw_string(font, Vector2(56.0, 114.0), "难度选择  [Tab]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.82, 0.94))
	draw_string(font, Vector2(666.0, 114.0), "流派天赋  [B]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.82, 0.94))

	# Difficulty selectors
	for i in range(3):
		var prof := DifficultyConfig.get_profile(i)
		var rect: Rect2 = _diff_rects[i]
		var active := (CombatStats.difficulty_tier == i)
		var col: Color = prof["color"]
		draw_rect(rect, Color(col.r, col.g, col.b, 0.22) if active else Color(0.07, 0.09, 0.15, 0.9))
		draw_rect(rect, col if active else Color(0.26, 0.34, 0.48, 0.75), false, 2.2 if active else 1.2)
		draw_string(font, rect.position + Vector2(0.0, 22.0), "%s" % prof["name"], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14, col if active else Color.WHITE)
		var sub := "HP %.1fx | 读条 %.2fx" % [prof["hp_mult"], prof["cast_speed_mult"]]
		draw_string(font, rect.position + Vector2(0.0, 40.0), sub, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10.5, Color(0.78, 0.84, 0.94))

	# Talent selectors
	for i in range(3):
		var tprof := TalentBuild.get_profile(i)
		var rect: Rect2 = _talent_rects[i]
		var active := (CombatStats.talent_spec == i)
		var col: Color = tprof["color"]
		draw_rect(rect, Color(col.r, col.g, col.b, 0.22) if active else Color(0.07, 0.09, 0.15, 0.9))
		draw_rect(rect, col if active else Color(0.26, 0.34, 0.48, 0.75), false, 2.2 if active else 1.2)
		draw_string(font, rect.position + Vector2(0.0, 21.0), str(tprof["name"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13, col if active else Color.WHITE)
		draw_string(font, rect.position + Vector2(4.0, 40.0), str(tprof["summary"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0, 9.5, Color(0.78, 0.84, 0.94))

	# 3x2 Data-Driven Encounter Cards
	var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
	for i in range(mini(encounters.size(), _card_rects.size())):
		var cfg: EncounterConfig = encounters[i]
		var rect: Rect2 = _card_rects[i]
		var selected := (selected_encounter_idx == i)
		var accent := cfg.accent_color
		var rec := SaveManager.get_record(cfg.encounter_key, CombatStats.difficulty_tier)

		draw_rect(rect, Color(0.08, 0.11, 0.18, 0.94) if selected else Color(0.06, 0.08, 0.14, 0.88))
		if selected:
			draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.12))
		draw_rect(rect, accent if selected else Color(0.24, 0.32, 0.46, 0.8), false, 2.8 if selected else 1.4)

		draw_string(font, rect.position + Vector2(14.0, 24.0), "[%d] %s" % [i + 1, cfg.tag], HORIZONTAL_ALIGNMENT_LEFT, -1, 11.5, accent)
		draw_string(font, rect.position + Vector2(14.0, 50.0), cfg.title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 94.0, 16.5, Color.WHITE)
		draw_string(font, rect.position + Vector2(14.0, 76.0), cfg.description, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.5, Color(0.75, 0.82, 0.92))

		if is_mythic and not cfg.mythic_note.is_empty():
			draw_string(font, rect.position + Vector2(14.0, 100.0), cfg.mythic_note, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.5, Color(0.88, 0.45, 1.0))
		elif not cfg.mechanic_tags.is_empty():
			draw_string(font, rect.position + Vector2(14.0, 100.0), "机制: " + " · ".join(cfg.mechanic_tags), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.5, Color(0.56, 0.72, 0.90))

		# Saved Grade Badge
		var badge_rect := Rect2(rect.end.x - 68.0, rect.position.y + 12.0, 54.0, 40.0)
		var cleared := bool(rec.get("cleared", false))
		var grade := str(rec.get("best_grade", "-"))
		var grade_col := _grade_color(grade) if cleared else Color(0.35, 0.42, 0.54)
		draw_rect(badge_rect, Color(0.05, 0.07, 0.12, 0.95))
		draw_rect(badge_rect, grade_col, false, 2.0)
		draw_string(font, badge_rect.position + Vector2(0.0, 28.0), grade if cleared else "--", HORIZONTAL_ALIGNMENT_CENTER, badge_rect.size.x, 20, grade_col)

		# Record strip at bottom of card
		var rec_y := rect.end.y - 44.0
		draw_line(Vector2(rect.position.x + 12.0, rec_y - 10.0), Vector2(rect.end.x - 12.0, rec_y - 10.0), Color(0.2, 0.28, 0.42, 0.7), 1.0)
		if cleared:
			var best_t := float(rec.get("best_time", 0.0))
			var best_dps := float(rec.get("best_dps", 0.0))
			var no_hit := bool(rec.get("no_hit_cleared", false))
			var rec_line := "最快 %.1fs | DPS %.1f | 通关 %d次" % [best_t, best_dps, int(rec.get("clears", 1))]
			draw_string(font, Vector2(rect.position.x + 14.0, rec_y + 10.0), rec_line, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.8, Color(0.45, 0.92, 1.0))
			if no_hit:
				draw_string(font, Vector2(rect.position.x + 14.0, rec_y + 30.0), "★ 零受击无伤徽章已达成", HORIZONTAL_ALIGNMENT_LEFT, -1, 10.8, Color(1.0, 0.88, 0.32))
			else:
				draw_string(font, Vector2(rect.position.x + 14.0, rec_y + 30.0), "最佳流派: %s" % str(rec.get("best_talent_name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10.5, Color(0.68, 0.76, 0.88))
		else:
			draw_string(font, Vector2(rect.position.x + 14.0, rec_y + 14.0), "未通关 — 选中按 Enter 或双击开战", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.8, Color(0.52, 0.6, 0.72))

	# Tutorial, Primary Launch & Training Room Buttons
	var tut_done := SaveManager.is_tutorial_completed()
	var tut_col := Color(0.38, 0.92, 0.62) if tut_done else Color(1.0, 0.86, 0.28)
	draw_rect(_tutorial_btn_rect, Color(tut_col.r, tut_col.g, tut_col.b, 0.16))
	draw_rect(_tutorial_btn_rect, tut_col, false, 2.0)
	var tut_lbl := "新手教学 [T]  (已完成 ✓)" if tut_done else "★ 3步新手教学 [T]  (推荐首次体验)"
	draw_string(font, _tutorial_btn_rect.position + Vector2(0.0, 33.0), tut_lbl, HORIZONTAL_ALIGNMENT_CENTER, _tutorial_btn_rect.size.x, 13.5, tut_col)

	var glow := 0.5 + 0.5 * sin(_pulse)
	var btn_col := Color(0.22, 0.86, 1.0).lerp(Color(1.0, 0.86, 0.32), glow * 0.45)
	draw_rect(_start_btn_rect, Color(btn_col.r, btn_col.g, btn_col.b, 0.24))
	draw_rect(_start_btn_rect, btn_col, false, 2.5)
	var sel_title := encounters[selected_encounter_idx].title if not encounters.is_empty() else ""
	draw_string(font, _start_btn_rect.position + Vector2(0.0, 33.0), "进入试炼：%s  [Enter]" % sel_title, HORIZONTAL_ALIGNMENT_CENTER, _start_btn_rect.size.x, 14.5, Color.WHITE)

	draw_rect(_training_btn_rect, Color(0.16, 0.24, 0.36, 0.88))
	draw_rect(_training_btn_rect, Color(0.45, 0.92, 1.0), false, 2.0)
	draw_string(font, _training_btn_rect.position + Vector2(0.0, 33.0), "训练木桩房  [0]", HORIZONTAL_ALIGNMENT_CENTER, _training_btn_rect.size.x, 14.5, Color(0.45, 0.94, 1.0))

	draw_string(font, Vector2(56.0, 700.0), "方向键/鼠标 选关 | 1-6 开战 | T 教学 | 0 木桩房 | Tab 难度 | B 流派 | M 静音 | 战斗中 Esc 暂停与无障碍设置", HORIZONTAL_ALIGNMENT_CENTER, 1168.0, 11.0, Color(0.62, 0.7, 0.84))


func _grade_color(grade: String) -> Color:
	match grade:
		"S":
			return Color(1.0, 0.88, 0.28)
		"A":
			return Color(0.32, 0.92, 1.0)
		"B":
			return Color(0.38, 0.92, 0.62)
		_:
			return Color(0.75, 0.8, 0.88)
