class_name MainMenuController
extends Control
## Visual Boss Rush Trial Hall Lobby with live SaveManager badge wall,
## Difficulty & Talent Build selectors, and Mouse / Keyboard / Gamepad navigation.

const ENCOUNTERS: Array[Dictionary] = [
	{
		"key": "elite",
		"mode": ArenaController.EncounterMode.ELITE_ONLY,
		"tag": "TRIAL 01",
		"title": "精英·奥术巡逻兵",
		"desc": "近身顺劈 + 青金追踪弹 + 紫条护盾（三色入门）",
		"accent": Color(0.32, 0.85, 1.0),
	},
	{
		"key": "void_weaver",
		"mode": ArenaController.EncounterMode.BOSS_ONLY,
		"tag": "BOSS 01",
		"title": "虚空织法者·艾尔德",
		"desc": "P1 瞬移激光/虹吸回血 · P2 高台魔典双线打断",
		"accent": Color(0.76, 0.42, 1.0),
	},
	{
		"key": "vaelk",
		"mode": ArenaController.EncounterMode.VAELK_ONLY,
		"tag": "BOSS 02",
		"title": "大裁判官·瓦尔克",
		"desc": "3 阶段：冲锋撞柱自晕 · 祭司+紫条双控 · 踩圈塔",
		"accent": Color(1.0, 0.82, 0.28),
	},
	{
		"key": "ragg",
		"mode": ArenaController.EncounterMode.RAGG_ONLY,
		"tag": "BOSS 03",
		"title": "炎魔唤法者·拉格",
		"desc": "2 阶段：熔岩火圈 · 烈焰新星 · 灼热连线 · 自爆火灵",
		"accent": Color(1.0, 0.44, 0.18),
	},
	{
		"key": "gauntlet",
		"mode": ArenaController.EncounterMode.GAUNTLET,
		"tag": "GAUNTLET",
		"title": "全 4 战 Boss Rush 连战",
		"desc": "巡逻兵 → 艾尔德 → 瓦尔克 → 拉格（无缝全阵容试炼）",
		"accent": Color(0.35, 1.0, 0.72),
	},
]

var selected_encounter_idx: int = 4
var _diff_rects: Array[Rect2] = []
var _talent_rects: Array[Rect2] = []
var _card_rects: Array[Rect2] = []
var _training_btn_rect: Rect2 = Rect2(950.0, 622.0, 274.0, 52.0)
var _start_btn_rect: Rect2 = Rect2(440.0, 622.0, 486.0, 52.0)
var _pulse: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_compute_layout()
	BgmSynth.set_intensity(0)
	queue_redraw()


func _compute_layout() -> void:
	_diff_rects.clear()
	for i in range(3):
		_diff_rects.append(Rect2(56.0 + float(i) * 196.0, 126.0, 184.0, 50.0))

	_talent_rects.clear()
	for i in range(3):
		_talent_rects.append(Rect2(666.0 + float(i) * 192.0, 126.0, 182.0, 50.0))

	_card_rects.clear()
	# Top row: 3 cards (Trial 1, Boss 1, Boss 2)
	for i in range(3):
		_card_rects.append(Rect2(56.0 + float(i) * 396.0, 214.0, 376.0, 178.0))
	# Bottom row: 2 wide cards (Boss 3, Full 4-stage Gauntlet)
	_card_rects.append(Rect2(56.0, 412.0, 574.0, 182.0))
	_card_rects.append(Rect2(650.0, 412.0, 574.0, 182.0))


func _process(delta: float) -> void:
	_pulse += delta * 4.0
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.physical_keycode == KEY_LEFT or kev.physical_keycode == KEY_A:
			selected_encounter_idx = posmod(selected_encounter_idx - 1, ENCOUNTERS.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_RIGHT or kev.physical_keycode == KEY_D:
			selected_encounter_idx = posmod(selected_encounter_idx + 1, ENCOUNTERS.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_UP or kev.physical_keycode == KEY_W:
			selected_encounter_idx = maxi(0, selected_encounter_idx - 3)
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_DOWN or kev.physical_keycode == KEY_S:
			selected_encounter_idx = mini(ENCOUNTERS.size() - 1, selected_encounter_idx + 3)
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_TAB:
			_select_difficulty(CombatStats.cycle_difficulty())
		elif kev.physical_keycode == KEY_B:
			_select_talent(CombatStats.cycle_talent())
		elif kev.physical_keycode == KEY_M:
			BgmSynth.toggle_mute()
		elif kev.physical_keycode == KEY_0:
			launch_training_room()
		elif kev.physical_keycode == KEY_ENTER or kev.physical_keycode == KEY_KP_ENTER or kev.physical_keycode == KEY_SPACE:
			launch_selected_trial()
		elif kev.physical_keycode >= KEY_1 and kev.physical_keycode <= KEY_5:
			selected_encounter_idx = kev.physical_keycode - KEY_1
			launch_selected_trial()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mpos := (event as InputEventMouseButton).position
		_handle_click(mpos, (event as InputEventMouseButton).double_click)


func _handle_click(pos: Vector2, is_double: bool) -> void:
	for i in range(_diff_rects.size()):
		if _diff_rects[i].has_point(pos):
			_select_difficulty(i)
			return
	for i in range(_talent_rects.size()):
		if _talent_rects[i].has_point(pos):
			_select_talent(i)
			return
	for i in range(_card_rects.size()):
		if _card_rects[i].has_point(pos):
			var already_selected := (selected_encounter_idx == i)
			selected_encounter_idx = i
			SfxSynth.play(&"hit", 0.04, -3.0)
			if is_double or already_selected:
				launch_selected_trial()
			return
	if _training_btn_rect.has_point(pos):
		launch_training_room()
		return
	if _start_btn_rect.has_point(pos):
		launch_selected_trial()


func _select_difficulty(tier: int) -> void:
	CombatStats.set_difficulty(tier)
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"kick", 0.04, -3.0)


func _select_talent(spec: int) -> void:
	CombatStats.set_talent(spec)
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"charge", 0.04, -3.0)


func launch_training_room() -> void:
	CombatStats.pending_encounter_mode = ArenaController.EncounterMode.TRAINING_ROOM
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"charge", 0.03, 1.0)
	get_tree().change_scene_to_file("res://scenes/main/arena.tscn")


func launch_selected_trial() -> void:
	var entry: Dictionary = ENCOUNTERS[selected_encounter_idx]
	CombatStats.pending_encounter_mode = int(entry["mode"])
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
	draw_string(font, Vector2(920.0, 56.0), "累计通关: %d 次" % SaveManager.get_total_clears(), HORIZONTAL_ALIGNMENT_RIGHT, 304.0, 15, Color(0.38, 0.94, 0.72))

	# Section labels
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

	# Encounter Cards with SaveManager records
	for i in range(ENCOUNTERS.size()):
		var enc: Dictionary = ENCOUNTERS[i]
		var rect: Rect2 = _card_rects[i]
		var selected := (selected_encounter_idx == i)
		var accent: Color = enc["accent"]
		var rec := SaveManager.get_record(str(enc["key"]), CombatStats.difficulty_tier)

		draw_rect(rect, Color(0.08, 0.11, 0.18, 0.94) if selected else Color(0.06, 0.08, 0.14, 0.88))
		if selected:
			draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.12))
		draw_rect(rect, accent if selected else Color(0.24, 0.32, 0.46, 0.8), false, 2.8 if selected else 1.4)

		# Tag & Title
		draw_string(font, rect.position + Vector2(16.0, 26.0), "[%d] %s" % [i + 1, enc["tag"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 11.5, accent)
		draw_string(font, rect.position + Vector2(16.0, 56.0), str(enc["title"]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 110.0, 18, Color.WHITE)
		draw_string(font, rect.position + Vector2(16.0, 84.0), str(enc["desc"]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32.0, 11.5, Color(0.75, 0.82, 0.92))

		# Saved Grade Badge (top-right of card)
		var badge_rect := Rect2(rect.end.x - 74.0, rect.position.y + 14.0, 58.0, 42.0)
		var cleared := bool(rec.get("cleared", false))
		var grade := str(rec.get("best_grade", "-"))
		var grade_col := _grade_color(grade) if cleared else Color(0.35, 0.42, 0.54)
		draw_rect(badge_rect, Color(0.05, 0.07, 0.12, 0.95))
		draw_rect(badge_rect, grade_col, false, 2.0)
		draw_string(font, badge_rect.position + Vector2(0.0, 29.0), grade if cleared else "--", HORIZONTAL_ALIGNMENT_CENTER, badge_rect.size.x, 22, grade_col)

		# Record strip at bottom of card
		var rec_y := rect.end.y - 44.0
		draw_line(Vector2(rect.position.x + 14.0, rec_y - 10.0), Vector2(rect.end.x - 14.0, rec_y - 10.0), Color(0.2, 0.28, 0.42, 0.7), 1.0)
		if cleared:
			var best_t := float(rec.get("best_time", 0.0))
			var best_dps := float(rec.get("best_dps", 0.0))
			var no_hit := bool(rec.get("no_hit_cleared", false))
			var rec_line := "最快 %.1fs  |  峰值 DPS %.1f  |  通关 %d 次" % [best_t, best_dps, int(rec.get("clears", 1))]
			draw_string(font, Vector2(rect.position.x + 16.0, rec_y + 10.0), rec_line, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32.0, 11.5, Color(0.45, 0.92, 1.0))
			if no_hit:
				draw_string(font, Vector2(rect.position.x + 16.0, rec_y + 30.0), "★ 零受击零失误无伤徽章已达成", HORIZONTAL_ALIGNMENT_LEFT, -1, 11.5, Color(1.0, 0.88, 0.32))
			else:
				draw_string(font, Vector2(rect.position.x + 16.0, rec_y + 30.0), "最佳流派: %s" % str(rec.get("best_talent_name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.68, 0.76, 0.88))
		else:
			draw_string(font, Vector2(rect.position.x + 16.0, rec_y + 14.0), "当前难度尚未通关 — 选中并按 Enter 或双击开始挑战", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32.0, 11.5, Color(0.52, 0.6, 0.72))

	# Primary Launch Button & Training Room Button
	var glow := 0.5 + 0.5 * sin(_pulse)
	var btn_col := Color(0.22, 0.86, 1.0).lerp(Color(1.0, 0.86, 0.32), glow * 0.45)
	draw_rect(_start_btn_rect, Color(btn_col.r, btn_col.g, btn_col.b, 0.24))
	draw_rect(_start_btn_rect, btn_col, false, 2.5)
	var sel_title := str(ENCOUNTERS[selected_encounter_idx]["title"])
	draw_string(font, _start_btn_rect.position + Vector2(0.0, 33.0), "进入试炼：%s  [Enter]" % sel_title, HORIZONTAL_ALIGNMENT_CENTER, _start_btn_rect.size.x, 14.5, Color.WHITE)

	draw_rect(_training_btn_rect, Color(0.16, 0.24, 0.36, 0.88))
	draw_rect(_training_btn_rect, Color(0.45, 0.92, 1.0), false, 2.0)
	draw_string(font, _training_btn_rect.position + Vector2(0.0, 33.0), "训练木桩房  [0]", HORIZONTAL_ALIGNMENT_CENTER, _training_btn_rect.size.x, 14.5, Color(0.45, 0.94, 1.0))

	# Footer hint
	draw_string(font, Vector2(56.0, 700.0), "方向键/WASD/鼠标 选关 | Enter/双击 开战 | 0 训练房 | Tab 难度 | B 流派 | M 静音 | 战斗中 F 切瞄准 · Esc 暂停", HORIZONTAL_ALIGNMENT_CENTER, 1168.0, 11.0, Color(0.62, 0.7, 0.84))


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
