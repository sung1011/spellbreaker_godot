class_name MainMenuController
extends Control
## High-craft Boss Rush Trial Hall Lobby (v0.95 + Visual Overhaul):
## Atmospheric cathedral backdrop, framed Boss Portraits on all 7 EncounterConfig .tres cards (4+3 grid),
## 2 clickable Relic Slots ([Q]/[E]), SaveManager badge walls, Mythic previews & F11 Fullscreen toggle.

const ENCOUNTER_PATHS: Array[String] = [
	"res://data/encounters/01_elite.tres",
	"res://data/encounters/02_void_weaver.tres",
	"res://data/encounters/03_vaelk.tres",
	"res://data/encounters/04_ragg.tres",
	"res://data/encounters/05_twins.tres",
	"res://data/encounters/06_archon.tres",
	"res://data/encounters/07_gauntlet.tres",
]

const PORTRAIT_PATHS: Array[String] = [
	"res://assets/portraits/portrait_01_elite.png",
	"res://assets/portraits/portrait_02_void_weaver.png",
	"res://assets/portraits/portrait_03_vaelk.png",
	"res://assets/portraits/portrait_04_ragg.png",
	"res://assets/portraits/portrait_05_twins.png",
	"res://assets/portraits/portrait_06_archon.png",
	"res://assets/portraits/portrait_07_gauntlet.png",
]

const TEX_LOBBY_BG := preload("res://assets/backgrounds/sanctum_lobby_bg.jpg")

var encounters: Array[EncounterConfig] = []
var selected_encounter_idx: int = 6
var _portraits: Array[Texture2D] = []
var _diff_rects: Array[Rect2] = []
var _talent_rects: Array[Rect2] = []
var _relic_rects: Array[Rect2] = []
var _card_rects: Array[Rect2] = []
var _tutorial_btn_rect: Rect2 = Rect2(56.0, 610.0, 356.0, 50.0)
var _start_btn_rect: Rect2 = Rect2(436.0, 610.0, 490.0, 50.0)
var _training_btn_rect: Rect2 = Rect2(950.0, 610.0, 274.0, 50.0)
var _affix_btn_rect: Rect2 = Rect2(552.0, 22.0, 336.0, 36.0)
var _fullscreen_btn_rect: Rect2 = Rect2(900.0, 22.0, 102.0, 36.0)
var _pulse: float = 0.0
var _embers: Array[Dictionary] = []
var _card_hover: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _last_hover_idx: int = -1
var _curtain_alpha: float = 1.0
var _transition_target: String = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_encounter_configs()
	_load_portraits()
	_compute_layout()
	_init_embers()
	BgmSynth.set_boss_theme(&"default")
	BgmSynth.set_intensity(0)
	_curtain_alpha = 1.0
	_transition_target = ""
	queue_redraw()


func _load_encounter_configs() -> void:
	encounters.clear()
	for path: String in ENCOUNTER_PATHS:
		var res := load(path) as EncounterConfig
		if res != null:
			encounters.append(res)
	selected_encounter_idx = clampi(selected_encounter_idx, 0, maxi(0, encounters.size() - 1))


func _load_portraits() -> void:
	_portraits.clear()
	for p: String in PORTRAIT_PATHS:
		_portraits.append(load(p) as Texture2D)


func _init_embers() -> void:
	_embers.clear()
	for i in range(42):
		_embers.append({
			"pos": Vector2(randf_range(20.0, 1260.0), randf_range(20.0, 700.0)),
			"vy": randf_range(-26.0, -9.0),
			"phase": randf_range(0.0, TAU),
			"r": randf_range(1.3, 3.0),
			"col": Color(1.0, 0.84, 0.36) if (i % 2 == 0) else Color(0.28, 0.88, 1.0),
		})


func _compute_layout() -> void:
	_diff_rects.clear()
	for i in range(3):
		_diff_rects.append(Rect2(56.0 + float(i) * 190.0, 96.0, 180.0, 42.0))

	_talent_rects.clear()
	for i in range(3):
		_talent_rects.append(Rect2(656.0 + float(i) * 192.0, 96.0, 184.0, 42.0))

	_relic_rects.clear()
	_relic_rects.append(Rect2(56.0, 148.0, 574.0, 36.0))
	_relic_rects.append(Rect2(650.0, 148.0, 574.0, 36.0))

	_card_rects.clear()
	# Top row: 4 cards (Elite, Boss 1, Boss 2, Boss 3)
	for i in range(4):
		_card_rects.append(Rect2(56.0 + float(i) * 296.0, 198.0, 280.0, 188.0))
	# Bottom row: 3 flagship cards (Boss 4 Twins, Boss 5 Archon, Full 6-Stage Boss Rush)
	for i in range(3):
		_card_rects.append(Rect2(56.0 + float(i) * 396.0, 400.0, 376.0, 188.0))


func _process(delta: float) -> void:
	_pulse += delta * 3.8
	if not _transition_target.is_empty():
		_curtain_alpha = minf(1.0, _curtain_alpha + delta * 5.6)
		if _curtain_alpha >= 1.0:
			var target := _transition_target
			_transition_target = ""
			get_tree().change_scene_to_file(target)
			return
	elif _curtain_alpha > 0.0:
		_curtain_alpha = maxf(0.0, _curtain_alpha - delta * 3.8)
	for e: Dictionary in _embers:
		var p: Vector2 = e["pos"]
		p.y += float(e["vy"]) * delta
		p.x += sin(_pulse * 0.6 + float(e["phase"])) * 8.0 * delta
		if p.y < 8.0:
			p.y = 716.0
			p.x = randf_range(20.0, 1260.0)
		e["pos"] = p
	var mpos := get_local_mouse_position()
	var hov_now := -1
	for i in range(mini(_card_rects.size(), _card_hover.size())):
		var is_h := _card_rects[i].has_point(mpos)
		if is_h:
			hov_now = i
		_card_hover[i] = move_toward(_card_hover[i], 1.0 if is_h else 0.0, delta * 8.0)
	if hov_now != _last_hover_idx and hov_now >= 0:
		SfxSynth.play(&"ui_hover", 0.03, -7.0)
	_last_hover_idx = hov_now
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
			selected_encounter_idx = posmod(selected_encounter_idx - 4, encounters.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_DOWN or kev.physical_keycode == KEY_S:
			selected_encounter_idx = posmod(selected_encounter_idx + 4, encounters.size())
			SfxSynth.play(&"hit", 0.04, -4.0)
		elif kev.physical_keycode == KEY_TAB:
			_select_difficulty(CombatStats.cycle_difficulty())
		elif kev.physical_keycode == KEY_B:
			_select_talent(CombatStats.cycle_talent())
		elif kev.physical_keycode == KEY_V:
			_cycle_affixes()
		elif kev.physical_keycode == KEY_Q:
			_cycle_relic_slot(0)
		elif kev.physical_keycode == KEY_E:
			_cycle_relic_slot(1)
		elif kev.physical_keycode == KEY_M:
			SaveManager.set_setting("bgm_muted", not BgmSynth.muted)
		elif kev.physical_keycode == KEY_T:
			launch_tutorial()
		elif kev.physical_keycode == KEY_0:
			launch_training_room()
		elif kev.physical_keycode == KEY_ENTER or kev.physical_keycode == KEY_KP_ENTER or kev.physical_keycode == KEY_SPACE:
			launch_selected_trial()
		elif kev.physical_keycode >= KEY_1 and kev.physical_keycode <= KEY_7:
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
	if _affix_btn_rect.has_point(pos):
		_cycle_affixes()
		return
	for i in range(_diff_rects.size()):
		if _diff_rects[i].has_point(pos):
			_select_difficulty(i)
			return
	for i in range(_talent_rects.size()):
		if _talent_rects[i].has_point(pos):
			_select_talent(i)
			return
	for i in range(_relic_rects.size()):
		if _relic_rects[i].has_point(pos):
			_cycle_relic_slot(i)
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


func _cycle_affixes() -> void:
	CombatStats.cycle_affix_preset()
	SfxSynth.play(&"stagger_break" if not CombatStats.active_affixes.is_empty() else &"hit", 0.04, -3.0)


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


func _cycle_relic_slot(slot_idx: int) -> void:
	CombatStats.cycle_relic_slot(slot_idx)
	SaveManager.save_relic_slots(CombatStats.equipped_relics[0], CombatStats.equipped_relics[1])
	SfxSynth.play(&"cast_interruptible", 0.04, -3.0)


func _begin_transition(scene_path: String) -> void:
	if not _transition_target.is_empty():
		return
	_transition_target = scene_path


func launch_tutorial() -> void:
	if not _transition_target.is_empty():
		return
	CombatStats.pending_encounter_mode = ArenaController.EncounterMode.TUTORIAL
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"interrupt", 0.03, 0.5)
	_begin_transition("res://scenes/main/arena.tscn")


func launch_training_room() -> void:
	if not _transition_target.is_empty():
		return
	CombatStats.pending_encounter_mode = ArenaController.EncounterMode.TRAINING_ROOM
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"charge", 0.03, 1.0)
	_begin_transition("res://scenes/main/arena.tscn")


func launch_selected_trial() -> void:
	if encounters.is_empty() or not _transition_target.is_empty():
		return
	var cfg: EncounterConfig = encounters[selected_encounter_idx]
	CombatStats.pending_encounter_mode = cfg.mode_id
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"interrupt", 0.03, 1.0)
	_begin_transition("res://scenes/main/arena.tscn")


func _draw_bevel_panel(rect: Rect2, fill_col: Color, border_col: Color, border_w: float = 1.6, corner_accent: bool = false) -> void:
	draw_rect(Rect2(rect.position + Vector2(3.0, 4.0), rect.size), Color(0.01, 0.02, 0.05, 0.62))
	draw_rect(rect, fill_col)
	draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 1.0, rect.size.x - 2.0, minf(22.0, rect.size.y * 0.34)), Color(1.0, 1.0, 1.0, 0.045))
	draw_rect(rect, border_col, false, border_w)
	if corner_accent:
		var c := border_col.lightened(0.28)
		var l := 9.0
		var p := rect.position
		var e := rect.end
		draw_line(p, p + Vector2(l, 0.0), c, 2.2)
		draw_line(p, p + Vector2(0.0, l), c, 2.2)
		draw_line(Vector2(e.x, p.y), Vector2(e.x - l, p.y), c, 2.2)
		draw_line(Vector2(e.x, p.y), Vector2(e.x, p.y + l), c, 2.2)
		draw_line(Vector2(p.x, e.y), Vector2(p.x + l, e.y), c, 2.2)
		draw_line(Vector2(p.x, e.y), Vector2(p.x, e.y - l), c, 2.2)
		draw_line(e, e - Vector2(l, 0.0), c, 2.2)
		draw_line(e, e - Vector2(0.0, l), c, 2.2)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return

	var mpos := get_local_mouse_position()

	# Full-bleed Gothic Sanctum Key Art Backdrop
	draw_texture_rect(TEX_LOBBY_BG, Rect2(0.0, 0.0, 1280.0, 720.0), false)

	for e: Dictionary in _embers:
		var ep: Vector2 = e["pos"]
		var er: float = e["r"]
		var ec: Color = e["col"]
		var tw := 0.4 + 0.6 * sin(_pulse + float(e["phase"]))
		draw_circle(ep, er * 2.4, Color(ec.r, ec.g, ec.b, 0.14 * tw))
		draw_circle(ep, er, Color(ec.r, ec.g, ec.b, 0.72 * tw))

	# Ornamental Header Strip
	draw_rect(Rect2(0.0, 0.0, 1280.0, 78.0), Color(0.03, 0.04, 0.09, 0.72))
	draw_line(Vector2(56.0, 78.0), Vector2(1224.0, 78.0), Color(1.0, 0.84, 0.36, 0.45), 1.5)
	draw_line(Vector2(56.0, 78.0), Vector2(460.0, 78.0), Color(0.28, 0.90, 1.0, 0.85), 2.5)

	var title_txt := "PROJECT SPELLBREAKER  //  断法者 v1.2"
	draw_string(font, Vector2(58.0, 44.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.02, 0.03, 0.06, 0.9))
	draw_string(font, Vector2(56.0, 42.0), title_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.90, 0.38))
	draw_string(font, Vector2(56.0, 66.0), "2D 横版跑轰 × MMO 团本试炼场  ·  5 大 Boss · 完美闪避 · 蓄力穿透重炮 · 团本 DBM 警报", HORIZONTAL_ALIGNMENT_LEFT, -1, 11.4, Color(0.76, 0.86, 0.98))

	# Clickable Mythic+ Affix Challenge pill ([V])
	var has_af := not CombatStats.active_affixes.is_empty()
	var af_col := Color(1.0, 0.62, 0.22) if has_af else Color(0.55, 0.68, 0.86)
	var af_hov := _affix_btn_rect.has_point(mpos)
	var af_bg := Color(0.18, 0.09, 0.04, 0.94 if af_hov else 0.88) if has_af else Color(0.06, 0.09, 0.16, 0.94 if af_hov else 0.86)
	_draw_bevel_panel(_affix_btn_rect, af_bg, af_col, 1.8 if has_af else 1.4, true)
	draw_string(font, _affix_btn_rect.position + Vector2(0.0, 23.0), "[V] " + CombatStats.get_affix_preset_label(), HORIZONTAL_ALIGNMENT_CENTER, _affix_btn_rect.size.x, 11.2, Color(1.0, 0.88, 0.44) if has_af else Color(0.80, 0.88, 0.98))

	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	var fs_hov := _fullscreen_btn_rect.has_point(mpos)
	_draw_bevel_panel(_fullscreen_btn_rect, Color(0.06, 0.10, 0.18, 0.94 if fs_hov else 0.86), Color(0.42, 0.88, 1.0, 0.8), 1.5, true)
	draw_string(font, _fullscreen_btn_rect.position + Vector2(0.0, 23.0), "退出全屏" if is_fs else "全屏 [F11]", HORIZONTAL_ALIGNMENT_CENTER, _fullscreen_btn_rect.size.x, 11.5, Color(0.76, 0.94, 1.0))

	var pill := Rect2(1014.0, 22.0, 210.0, 36.0)
	_draw_bevel_panel(pill, Color(0.05, 0.08, 0.15, 0.86), Color(0.35, 0.90, 0.72, 0.75), 1.5, true)
	draw_string(font, pill.position + Vector2(0.0, 24.0), "累计通关  %d 次" % SaveManager.get_total_clears(), HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 14.0, Color(0.42, 0.96, 0.76))

	# Difficulty selectors
	for i in range(3):
		var prof := DifficultyConfig.get_profile(i)
		var rect: Rect2 = _diff_rects[i]
		var active := (CombatStats.difficulty_tier == i)
		var hovered := rect.has_point(mpos)
		var col: Color = prof["color"]
		var bg := Color(col.r * 0.24, col.g * 0.24, col.b * 0.28, 0.90) if active else Color(0.05, 0.07, 0.13, 0.86 if not hovered else 0.94)
		_draw_bevel_panel(rect, bg, col if active else (col.darkened(0.3) if hovered else Color(0.28, 0.36, 0.52, 0.75)), 2.2 if active else 1.2, active)
		draw_string(font, rect.position + Vector2(0.0, 18.0), "%s [Tab]" % prof["name"] if active else "%s" % prof["name"], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13.0, col if active else Color.WHITE)
		var sub := "HP %.1fx | 读条 %.2fx" % [prof["hp_mult"], prof["cast_speed_mult"]]
		draw_string(font, rect.position + Vector2(0.0, 34.0), sub, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10.0, Color(0.80, 0.86, 0.95))

	# Talent selectors
	for i in range(3):
		var tprof := TalentBuild.get_profile(i)
		var rect: Rect2 = _talent_rects[i]
		var active := (CombatStats.talent_spec == i)
		var hovered := rect.has_point(mpos)
		var col: Color = tprof["color"]
		var bg := Color(col.r * 0.22, col.g * 0.22, col.b * 0.28, 0.90) if active else Color(0.05, 0.07, 0.13, 0.86 if not hovered else 0.94)
		_draw_bevel_panel(rect, bg, col if active else (col.darkened(0.3) if hovered else Color(0.28, 0.36, 0.52, 0.75)), 2.2 if active else 1.2, active)
		draw_string(font, rect.position + Vector2(0.0, 18.0), str(tprof["name"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12.5, col if active else Color.WHITE)
		draw_string(font, rect.position + Vector2(4.0, 34.0), str(tprof["summary"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0, 9.2, Color(0.80, 0.86, 0.95))

	# 2 Clickable Relic Slots ([Q] / [E])
	var equipped := CombatStats.get_equipped_relic_data()
	var slot_keys := ["Q", "E"]
	for i in range(2):
		var rect: Rect2 = _relic_rects[i]
		var relic: RelicData = equipped[i] if i < equipped.size() else null
		var col := relic.accent_color if relic != null else Color(0.45, 0.55, 0.72)
		var r_hov := rect.has_point(mpos)
		_draw_bevel_panel(rect, Color(col.r * 0.14, col.g * 0.14, col.b * 0.18, 0.92 if r_hov else 0.86), col, 1.8, true)
		var title_r := "◆ 圣物槽 %d [%s]：%s" % [i + 1, slot_keys[i], relic.display_name if relic != null else "空"]
		var desc_r := relic.description if relic != null else "点击切换圣物"
		draw_string(font, rect.position + Vector2(12.0, 23.0), title_r, HORIZONTAL_ALIGNMENT_LEFT, 245.0, 11.8, col)
		draw_string(font, rect.position + Vector2(258.0, 23.0), desc_r, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 270.0, 11.0, Color(0.86, 0.92, 0.98))

	# 4+3 Data-Driven Encounter Cards WITH Framed Boss Portraits & Smooth Hover Lift!
	var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
	for i in range(mini(encounters.size(), _card_rects.size())):
		var cfg: EncounterConfig = encounters[i]
		var hov_t: float = _card_hover[i] if i < _card_hover.size() else 0.0
		var rect: Rect2 = Rect2(_card_rects[i].position + Vector2(0.0, -3.5 * hov_t), _card_rects[i].size)
		var selected := (selected_encounter_idx == i)
		var hovered := hov_t > 0.05
		var accent := cfg.accent_color
		var rec := SaveManager.get_record(cfg.encounter_key, CombatStats.difficulty_tier)

		var card_bg := Color(0.075, 0.11, 0.19, 0.94) if selected else Color(0.045, 0.065, 0.12, lerpf(0.86, 0.94, hov_t))
		var b_col := accent if selected else Color(0.26, 0.34, 0.50, 0.78).lerp(accent.darkened(0.2), hov_t)
		_draw_bevel_panel(rect, card_bg, b_col, 2.6 if selected else lerpf(1.4, 2.0, hov_t), selected or hovered)
		if selected:
			var sel_pulse := 0.07 + 0.04 * (0.5 + 0.5 * sin(_pulse))
			draw_rect(rect, Color(accent.r, accent.g, accent.b, sel_pulse))
			draw_rect(rect.grow(2.5), Color(accent.r, accent.g, accent.b, 0.22 + 0.16 * (0.5 + 0.5 * sin(_pulse))), false, 1.5)

		# Framed Boss Portrait sized cleanly for both narrow (280px) & wide (376px) cards
		var p_sz := 66.0 if rect.size.x < 320.0 else 86.0
		var port_rect := Rect2(rect.position + Vector2(10.0, 12.0), Vector2(p_sz, p_sz))
		if i < _portraits.size() and _portraits[i] != null:
			draw_texture_rect(_portraits[i], port_rect, false)
		draw_rect(port_rect, accent if selected else Color(0.45, 0.55, 0.72, 0.8), false, 2.0)

		var tx := port_rect.end.x + 10.0
		var tw := rect.end.x - tx - 10.0
		var is_narrow := rect.size.x < 320.0
		draw_string(font, Vector2(tx, rect.position.y + 24.0), "[%d] %s" % [i + 1, cfg.tag], HORIZONTAL_ALIGNMENT_LEFT, tw - 48.0, 10.5, accent)
		draw_string(font, Vector2(tx, rect.position.y + 50.0), cfg.title, HORIZONTAL_ALIGNMENT_LEFT, tw - 48.0 if not is_narrow else tw, 13.8 if is_narrow else 15.5, Color.WHITE)
		var mech_y := rect.position.y + 114.0
		if is_narrow:
			draw_multiline_string(font, Vector2(rect.position.x + 12.0, rect.position.y + 94.0), cfg.description, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 9.8, 2, Color(0.78, 0.85, 0.95))
			mech_y = rect.position.y + 127.0
		else:
			draw_multiline_string(font, Vector2(tx, rect.position.y + 72.0), cfg.description, HORIZONTAL_ALIGNMENT_LEFT, tw, 10.2, 2, Color(0.78, 0.85, 0.95))
			mech_y = rect.position.y + 118.0

		if is_mythic and not cfg.mythic_note.is_empty():
			draw_string(font, Vector2(rect.position.x + 12.0, mech_y), cfg.mythic_note, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 9.8, Color(0.92, 0.50, 1.0))
		elif not cfg.mechanic_tags.is_empty():
			draw_string(font, Vector2(rect.position.x + 12.0, mech_y), "机制: " + " · ".join(cfg.mechanic_tags), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 9.8, Color(0.58, 0.78, 0.96))

		# Saved Grade Medallion top-right
		var badge_rect := Rect2(rect.end.x - 52.0, rect.position.y + 10.0, 42.0, 34.0)
		var cleared := bool(rec.get("cleared", false))
		var grade := str(rec.get("best_grade", "-"))
		var grade_col := _grade_color(grade) if cleared else Color(0.38, 0.44, 0.56)
		draw_rect(badge_rect, Color(0.03, 0.05, 0.10, 0.95))
		draw_rect(badge_rect, grade_col, false, 2.0)
		draw_string(font, badge_rect.position + Vector2(0.0, 24.0), grade if cleared else "--", HORIZONTAL_ALIGNMENT_CENTER, badge_rect.size.x, 17, grade_col)

		# Record strip at bottom of card
		var rec_y := rect.end.y - 44.0
		draw_line(Vector2(rect.position.x + 10.0, rec_y - 10.0), Vector2(rect.end.x - 10.0, rec_y - 10.0), Color(0.28, 0.38, 0.56, 0.65), 1.0)
		if cleared:
			var best_t := float(rec.get("best_time", 0.0))
			var best_dps := float(rec.get("best_dps", 0.0))
			var no_hit := bool(rec.get("no_hit_cleared", false))
			var rec_line := "最快 %.1fs | DPS %.1f | %d次" % [best_t, best_dps, int(rec.get("clears", 1))]
			draw_string(font, Vector2(rect.position.x + 12.0, rec_y + 10.0), rec_line, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 10.2, Color(0.45, 0.94, 1.0))
			if no_hit:
				draw_string(font, Vector2(rect.position.x + 12.0, rec_y + 30.0), "★ 零受击无伤徽章已达成", HORIZONTAL_ALIGNMENT_LEFT, -1, 10.2, Color(1.0, 0.88, 0.32))
			else:
				draw_string(font, Vector2(rect.position.x + 12.0, rec_y + 30.0), "最佳流派: %s" % str(rec.get("best_talent_name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 10.0, Color(0.72, 0.80, 0.92))
		else:
			draw_string(font, Vector2(rect.position.x + 12.0, rec_y + 16.0), "未通关 — 选中按 Enter 或双击开战", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 10.2, Color(0.58, 0.68, 0.82))

	# Bottom Stylized Action Bar Buttons
	var tut_done := SaveManager.is_tutorial_completed()
	var tut_col := Color(0.38, 0.94, 0.64) if tut_done else Color(1.0, 0.86, 0.28)
	var tut_hov := _tutorial_btn_rect.has_point(mpos)
	_draw_bevel_panel(_tutorial_btn_rect, Color(tut_col.r * 0.16, tut_col.g * 0.16, tut_col.b * 0.16, 0.90 if tut_hov else 0.82), tut_col, 2.2, true)
	var tut_lbl := "新手教学 [T]  (已完成 ✓)" if tut_done else "★ 3步新手教学 [T]  (推荐首次体验)"
	draw_string(font, _tutorial_btn_rect.position + Vector2(0.0, 32.0), tut_lbl, HORIZONTAL_ALIGNMENT_CENTER, _tutorial_btn_rect.size.x, 13.5, tut_col)

	var glow := 0.5 + 0.5 * sin(_pulse)
	var btn_col := Color(0.24, 0.88, 1.0).lerp(Color(1.0, 0.86, 0.32), glow * 0.45)
	var start_hov := _start_btn_rect.has_point(mpos)
	_draw_bevel_panel(_start_btn_rect, Color(btn_col.r * 0.24, btn_col.g * 0.24, btn_col.b * 0.28, 0.96 if start_hov else 0.88), btn_col, 2.8, true)
	var sel_title := encounters[selected_encounter_idx].title if not encounters.is_empty() else ""
	draw_string(font, _start_btn_rect.position + Vector2(0.0, 32.0), "◆  进入试炼：%s  [Enter]" % sel_title, HORIZONTAL_ALIGNMENT_CENTER, _start_btn_rect.size.x, 14.5, Color.WHITE)

	var tr_col := Color(0.45, 0.92, 1.0)
	var tr_hov := _training_btn_rect.has_point(mpos)
	_draw_bevel_panel(_training_btn_rect, Color(0.08, 0.14, 0.24, 0.94 if tr_hov else 0.86), tr_col, 2.0, true)
	draw_string(font, _training_btn_rect.position + Vector2(0.0, 32.0), "训练木桩房  [0]", HORIZONTAL_ALIGNMENT_CENTER, _training_btn_rect.size.x, 14.0, tr_col)

	draw_string(font, Vector2(56.0, 692.0), "1-7 选关  |  Q/E 切圣物  |  Tab 难度  |  B 流派  |  T 教学  |  0 木桩  |  F11 全屏  |  战斗中 Esc 改键与设置", HORIZONTAL_ALIGNMENT_CENTER, 1168.0, 11.0, Color(0.68, 0.78, 0.92))

	if _curtain_alpha > 0.005:
		draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.015, 0.02, 0.045, clampf(_curtain_alpha, 0.0, 1.0)))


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
