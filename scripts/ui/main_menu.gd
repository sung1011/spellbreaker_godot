class_name MainMenuController
extends Control
## Project Spellbreaker v2.0 Commercial Front-End Architecture:
## - Screen.TITLE: Full-bleed painterly key art Splash Screen with clean vertical game menu.
## - Screen.CAMPAIGN_MAP: Interactive 5-Act Gothic Citadel Progression World Map with boss portrait medallions & chapter dossier.
## - Screen.BOSS_RUSH: Clean 7-card Trial & Gauntlet Gallery with illustrated portraits.
## - Dedicated Armory Modal (Difficulty, Talent Spec, 2 Relic Slots, Mythic+ Affixes) & Settings Modal.

enum Screen { TITLE, CAMPAIGN_MAP, BOSS_RUSH }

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

const TEX_TITLE_BG := preload("res://assets/backgrounds/title_key_art.jpg")
const TEX_WORLD_MAP_BG := preload("res://assets/backgrounds/world_map_bg.jpg")
const TEX_LOBBY_BG := preload("res://assets/backgrounds/sanctum_lobby_bg.jpg")

const CAMPAIGN_ACTS := [
	{
		"act": 1,
		"roman": "I",
		"key": "campaign_act_1",
		"boss_key": "void_weaver",
		"portrait_idx": 1,
		"mode_id": ArenaController.EncounterMode.BOSS_ONLY,
		"name": "第一幕 · 幽影长廊",
		"en": "ACT I // VOID NAVE",
		"boss": "虚空织法者 · 艾尔德",
		"lore": "月光穿透彩绘玫瑰窗，虚空魔典在高台低语。穿越长廊肃清奥术巡逻兵，直面虹吸回血的织法者。",
		"mechanics": "横版跑图 · 高台魔典双线断法 · 虹吸青金打断 · 虚空激光闪避",
		"pos": Vector2(215.0, 454.0),
		"color": Color(0.76, 0.44, 1.0),
	},
	{
		"act": 2,
		"roman": "II",
		"key": "campaign_act_2",
		"boss_key": "vaelk",
		"portrait_idx": 2,
		"mode_id": ArenaController.EncounterMode.VAELK_ONLY,
		"name": "第二幕 · 猩红裁判所",
		"en": "ACT II // CRIMSON INQUISITOR HALL",
		"boss": "大裁判官 · 瓦尔克",
		"lore": "火炬照亮血红圣殿战旗，狂热祭司正在咏唱复苏祷言。诱使圣枪撞碎石柱，击破三阶段双控试炼。",
		"mechanics": "祭司打断 · 圣枪撞柱自晕 · 紫条击晕 · 符文踩圈塔",
		"pos": Vector2(445.0, 386.0),
		"color": Color(1.0, 0.78, 0.30),
	},
	{
		"act": 3,
		"roman": "III",
		"key": "campaign_act_3",
		"boss_key": "ragg",
		"portrait_idx": 3,
		"mode_id": ArenaController.EncounterMode.RAGG_ONLY,
		"name": "第三幕 · 熔核锻炉",
		"en": "ACT III // MOLTEN CORE FOUNDRY",
		"boss": "炎魔唤法者 · 拉格",
		"lore": "圣殿地底岩浆瀑布轰鸣，铁栅之下烈焰涌动。跨越喷发火泉，击晕自爆火灵并扯断灼热锁链。",
		"mechanics": "地热喷发陷阱 · 灼热锁链拉断 · 自爆火灵击晕 · 烈焰新星踢断",
		"pos": Vector2(745.0, 462.0),
		"color": Color(1.0, 0.44, 0.18),
	},
	{
		"act": 4,
		"roman": "IV",
		"key": "campaign_act_4",
		"boss_key": "twins",
		"portrait_idx": 4,
		"mode_id": ArenaController.EncounterMode.TWINS_ONLY,
		"name": "第四幕 · 日月星象塔",
		"en": "ACT IV // ECLIPSE OBSERVATORY",
		"boss": "双子魔导 · 索尔 & 露娜",
		"lore": "巨大黄铜星盘在星穹穹顶缓缓转动。地面日冕与高台月蚀共享生命池，唯有青金与紫条双线协同方可破局。",
		"mechanics": "共享血池与破防条 · 高台露娜紫条 · 地面索尔青金条 · 星界连线",
		"pos": Vector2(982.0, 316.0),
		"color": Color(0.54, 0.88, 1.0),
	},
	{
		"act": 5,
		"roman": "V",
		"key": "campaign_act_5",
		"boss_key": "archon",
		"portrait_idx": 5,
		"mode_id": ArenaController.EncounterMode.ARCHON_ONLY,
		"name": "第五幕 · 奥术奇点圣坛",
		"en": "ACT V // SINGULARITY APEX",
		"boss": "大断法审判长 · 奥术奇点",
		"lore": "高悬于次元漩涡之巅的破碎圣坛。突破禁军守卫，直面双镜像分身、扫荡光墙与三阶段奇点坍缩狂暴！",
		"mechanics": "双镜像分身 · 扫荡光墙极限闪避 · 符文塔 · P3 软狂暴倒计时",
		"pos": Vector2(640.0, 196.0),
		"color": Color(0.32, 0.96, 1.0),
	},
]

var current_screen: Screen = Screen.TITLE
var encounters: Array[EncounterConfig] = []
var selected_encounter_idx: int = 6
var selected_act_idx: int = 0
var selected_title_idx: int = 0

var armory_open: bool = false
var settings_open: bool = false

var _portraits: Array[Texture2D] = []
var _title_btn_rects: Array[Rect2] = []
var _diff_rects: Array[Rect2] = []
var _talent_rects: Array[Rect2] = []
var _relic_rects: Array[Rect2] = []
var _card_rects: Array[Rect2] = []
var _map_node_rects: Array[Rect2] = []
var _nav_rects: Dictionary = {}

var _map_play_act_rect := Rect2(860.0, 616.0, 212.0, 46.0)
var _map_direct_boss_rect := Rect2(1082.0, 616.0, 146.0, 46.0)
var _map_armory_pill_rect := Rect2(860.0, 566.0, 368.0, 38.0)

var _tutorial_btn_rect: Rect2 = Rect2(56.0, 622.0, 344.0, 48.0)
var _start_btn_rect: Rect2 = Rect2(424.0, 622.0, 504.0, 48.0)
var _training_btn_rect: Rect2 = Rect2(952.0, 622.0, 272.0, 48.0)
var _affix_btn_rect: Rect2 = Rect2(260.0, 494.0, 760.0, 44.0)
var _modal_close_rect: Rect2 = Rect2(944.0, 120.0, 88.0, 34.0)
var _settings_row_rects: Array[Rect2] = []

var _pulse: float = 0.0
var _embers: Array[Dictionary] = []
var _hover_title: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _card_hover: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _last_hover_id: int = -1
var _curtain_alpha: float = 1.0
var _transition_target: String = ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_load_encounter_configs()
	_load_portraits()
	_compute_layout()
	_init_embers()

	match CombatStats.pending_menu_view:
		&"map":
			current_screen = Screen.CAMPAIGN_MAP
		&"boss_rush":
			current_screen = Screen.BOSS_RUSH
		_:
			current_screen = Screen.TITLE
	CombatStats.pending_menu_view = &"title"

	# Highlight first uncleared Campaign Act automatically on World Map
	selected_act_idx = _get_recommended_act_idx()

	BgmSynth.set_boss_theme(&"default")
	BgmSynth.set_intensity(0)
	_curtain_alpha = 1.0
	_transition_target = ""
	queue_redraw()


func _get_recommended_act_idx() -> int:
	for i in range(CAMPAIGN_ACTS.size()):
		var act_info: Dictionary = CAMPAIGN_ACTS[i]
		var rec := SaveManager.get_record(str(act_info["key"]), CombatStats.difficulty_tier)
		if not bool(rec.get("cleared", false)):
			return i
	return 0


func _get_cleared_acts_count() -> int:
	var c := 0
	for act_info: Dictionary in CAMPAIGN_ACTS:
		var r1 := SaveManager.get_record(str(act_info["key"]), CombatStats.difficulty_tier)
		var r2 := SaveManager.get_record(str(act_info["boss_key"]), CombatStats.difficulty_tier)
		if bool(r1.get("cleared", false)) or bool(r2.get("cleared", false)):
			c += 1
	return c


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
	for i in range(44):
		_embers.append({
			"pos": Vector2(randf_range(20.0, 1260.0), randf_range(20.0, 700.0)),
			"vy": randf_range(-28.0, -10.0),
			"phase": randf_range(0.0, TAU),
			"r": randf_range(1.4, 3.2),
			"col": Color(1.0, 0.84, 0.36) if (i % 2 == 0) else Color(0.28, 0.90, 1.0),
		})


func _compute_layout() -> void:
	# Title Screen clean vertical commercial menu (left column)
	_title_btn_rects.clear()
	for i in range(6):
		_title_btn_rects.append(Rect2(74.0, 272.0 + float(i) * 58.0, 344.0, 48.0))

	# Top Navigation Bar for World Map & Boss Rush screens
	_nav_rects = {
		"title": Rect2(44.0, 18.0, 126.0, 38.0),
		"map": Rect2(182.0, 18.0, 152.0, 38.0),
		"boss_rush": Rect2(346.0, 18.0, 158.0, 38.0),
		"armory": Rect2(886.0, 18.0, 182.0, 38.0),
		"settings": Rect2(1080.0, 18.0, 156.0, 38.0),
	}

	# World Map 5 Chapter Node Hitboxes
	_map_node_rects.clear()
	for act_info: Dictionary in CAMPAIGN_ACTS:
		var pt: Vector2 = act_info["pos"]
		_map_node_rects.append(Rect2(pt - Vector2(44.0, 44.0), Vector2(88.0, 88.0)))

	# Armory Modal selectors (3 Difficulty, 3 Talent, 2 Relic Slots)
	_diff_rects.clear()
	for i in range(3):
		_diff_rects.append(Rect2(260.0 + float(i) * 258.0, 198.0, 244.0, 56.0))

	_talent_rects.clear()
	for i in range(3):
		_talent_rects.append(Rect2(260.0 + float(i) * 258.0, 290.0, 244.0, 68.0))

	_relic_rects.clear()
	_relic_rects.append(Rect2(260.0, 394.0, 760.0, 42.0))
	_relic_rects.append(Rect2(260.0, 444.0, 760.0, 42.0))

	# Settings Modal rows
	_settings_row_rects.clear()
	for i in range(6):
		_settings_row_rects.append(Rect2(340.0, 200.0 + float(i) * 56.0, 600.0, 46.0))

	# Boss Rush 4+3 Encounter Cards
	_card_rects.clear()
	for i in range(4):
		_card_rects.append(Rect2(56.0 + float(i) * 296.0, 136.0, 280.0, 224.0))
	for i in range(3):
		_card_rects.append(Rect2(56.0 + float(i) * 396.0, 378.0, 376.0, 224.0))


func _process(delta: float) -> void:
	_pulse += delta * 3.6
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
		p.x += sin(_pulse * 0.55 + float(e["phase"])) * 9.0 * delta
		if p.y < 8.0:
			p.y = 716.0
			p.x = randf_range(20.0, 1260.0)
		e["pos"] = p

	var mpos := get_local_mouse_position()
	var hov_id := -1
	if not armory_open and not settings_open:
		if current_screen == Screen.TITLE:
			for i in range(_title_btn_rects.size()):
				var is_h := _title_btn_rects[i].has_point(mpos)
				if is_h:
					hov_id = 100 + i
					selected_title_idx = i
				_hover_title[i] = move_toward(_hover_title[i], 1.0 if (is_h or selected_title_idx == i) else 0.0, delta * 9.0)
		elif current_screen == Screen.BOSS_RUSH:
			for i in range(mini(_card_rects.size(), _card_hover.size())):
				var is_h := _card_rects[i].has_point(mpos)
				if is_h:
					hov_id = 200 + i
				_card_hover[i] = move_toward(_card_hover[i], 1.0 if is_h else 0.0, delta * 8.5)
		elif current_screen == Screen.CAMPAIGN_MAP:
			for i in range(_map_node_rects.size()):
				if _map_node_rects[i].has_point(mpos):
					hov_id = 300 + i
	if hov_id != _last_hover_id and hov_id >= 0:
		SfxSynth.play(&"ui_hover", 0.03, -7.0)
	_last_hover_id = hov_id
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _transition_target.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.physical_keycode == KEY_F11:
			_toggle_fullscreen()
			return
		if kev.physical_keycode == KEY_ESCAPE:
			if armory_open:
				armory_open = false
				SfxSynth.play(&"ui_click", 0.02, -5.0)
				return
			if settings_open:
				settings_open = false
				SfxSynth.play(&"ui_click", 0.02, -5.0)
				return
			if current_screen != Screen.TITLE:
				current_screen = Screen.TITLE
				SfxSynth.play(&"ui_click", 0.02, -5.0)
				return

		# Quick loadout hotkeys always available
		if kev.physical_keycode == KEY_TAB:
			_select_difficulty(CombatStats.cycle_difficulty())
			return
		elif kev.physical_keycode == KEY_B:
			_select_talent(CombatStats.cycle_talent())
			return
		elif kev.physical_keycode == KEY_Q:
			_cycle_relic_slot(0)
			return
		elif kev.physical_keycode == KEY_E:
			_cycle_relic_slot(1)
			return
		elif kev.physical_keycode == KEY_V:
			_cycle_affixes()
			return
		elif kev.physical_keycode == KEY_M:
			SaveManager.set_setting("bgm_muted", not BgmSynth.muted)
			return
		elif kev.physical_keycode == KEY_T:
			launch_tutorial()
			return
		elif kev.physical_keycode == KEY_0:
			launch_training_room()
			return

		if armory_open or settings_open:
			return

		if current_screen == Screen.TITLE:
			if kev.physical_keycode == KEY_UP or kev.physical_keycode == KEY_W:
				selected_title_idx = posmod(selected_title_idx - 1, _title_btn_rects.size())
				SfxSynth.play(&"ui_hover", 0.03, -5.0)
			elif kev.physical_keycode == KEY_DOWN or kev.physical_keycode == KEY_S:
				selected_title_idx = posmod(selected_title_idx + 1, _title_btn_rects.size())
				SfxSynth.play(&"ui_hover", 0.03, -5.0)
			elif kev.physical_keycode == KEY_ENTER or kev.physical_keycode == KEY_KP_ENTER or kev.physical_keycode == KEY_SPACE:
				_activate_title_option(selected_title_idx)
		elif current_screen == Screen.CAMPAIGN_MAP:
			if kev.physical_keycode == KEY_LEFT or kev.physical_keycode == KEY_A:
				selected_act_idx = posmod(selected_act_idx - 1, CAMPAIGN_ACTS.size())
				SfxSynth.play(&"ui_hover", 0.03, -4.0)
			elif kev.physical_keycode == KEY_RIGHT or kev.physical_keycode == KEY_D:
				selected_act_idx = posmod(selected_act_idx + 1, CAMPAIGN_ACTS.size())
				SfxSynth.play(&"ui_hover", 0.03, -4.0)
			elif kev.physical_keycode >= KEY_1 and kev.physical_keycode <= KEY_5:
				selected_act_idx = kev.physical_keycode - KEY_1
				launch_campaign_act(selected_act_idx + 1)
			elif kev.physical_keycode == KEY_ENTER or kev.physical_keycode == KEY_KP_ENTER or kev.physical_keycode == KEY_SPACE:
				launch_campaign_act(selected_act_idx + 1)
		elif current_screen == Screen.BOSS_RUSH and not encounters.is_empty():
			if kev.physical_keycode == KEY_LEFT or kev.physical_keycode == KEY_A:
				selected_encounter_idx = posmod(selected_encounter_idx - 1, encounters.size())
				SfxSynth.play(&"ui_hover", 0.03, -4.0)
			elif kev.physical_keycode == KEY_RIGHT or kev.physical_keycode == KEY_D:
				selected_encounter_idx = posmod(selected_encounter_idx + 1, encounters.size())
				SfxSynth.play(&"ui_hover", 0.03, -4.0)
			elif kev.physical_keycode == KEY_ENTER or kev.physical_keycode == KEY_KP_ENTER or kev.physical_keycode == KEY_SPACE:
				launch_selected_trial()
			elif kev.physical_keycode >= KEY_1 and kev.physical_keycode <= KEY_7:
				var idx := kev.physical_keycode - KEY_1
				if idx < encounters.size():
					selected_encounter_idx = idx
					launch_selected_trial()


func _gui_input(event: InputEvent) -> void:
	if not _transition_target.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		_handle_click(get_local_mouse_position(), mb.double_click)
		accept_event()


func _activate_title_option(idx: int) -> void:
	SfxSynth.play(&"ui_click", 0.02, -2.0)
	match idx:
		0:
			current_screen = Screen.CAMPAIGN_MAP
		1:
			current_screen = Screen.BOSS_RUSH
		2:
			armory_open = true
		3:
			launch_tutorial()
		4:
			launch_training_room()
		5:
			settings_open = true


func _handle_click(pos: Vector2, is_double: bool) -> void:
	if armory_open:
		if _modal_close_rect.has_point(pos) or not Rect2(220.0, 108.0, 840.0, 480.0).has_point(pos):
			armory_open = false
			SfxSynth.play(&"ui_click", 0.02, -4.0)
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
		if _affix_btn_rect.has_point(pos):
			_cycle_affixes()
		return

	if settings_open:
		if _modal_close_rect.has_point(pos) or not Rect2(290.0, 108.0, 700.0, 470.0).has_point(pos):
			settings_open = false
			SfxSynth.play(&"ui_click", 0.02, -4.0)
			return
		for i in range(_settings_row_rects.size()):
			if _settings_row_rects[i].has_point(pos):
				_toggle_setting_row(i)
				return
		return

	if current_screen == Screen.TITLE:
		for i in range(_title_btn_rects.size()):
			if _title_btn_rects[i].has_point(pos):
				selected_title_idx = i
				_activate_title_option(i)
				return
		return

	# Shared Top Navigation Bar on World Map & Boss Rush
	if (_nav_rects["title"] as Rect2).has_point(pos):
		current_screen = Screen.TITLE
		SfxSynth.play(&"ui_click", 0.02, -4.0)
		return
	if (_nav_rects["map"] as Rect2).has_point(pos):
		current_screen = Screen.CAMPAIGN_MAP
		SfxSynth.play(&"ui_click", 0.02, -4.0)
		return
	if (_nav_rects["boss_rush"] as Rect2).has_point(pos):
		current_screen = Screen.BOSS_RUSH
		SfxSynth.play(&"ui_click", 0.02, -4.0)
		return
	if (_nav_rects["armory"] as Rect2).has_point(pos):
		armory_open = true
		SfxSynth.play(&"ui_click", 0.02, -3.0)
		return
	if (_nav_rects["settings"] as Rect2).has_point(pos):
		settings_open = true
		SfxSynth.play(&"ui_click", 0.02, -3.0)
		return

	if current_screen == Screen.CAMPAIGN_MAP:
		for i in range(_map_node_rects.size()):
			if _map_node_rects[i].has_point(pos):
				var already := (selected_act_idx == i)
				selected_act_idx = i
				SfxSynth.play(&"ui_click", 0.02, -2.0)
				if is_double or already:
					launch_campaign_act(i + 1)
				return
		if _map_armory_pill_rect.has_point(pos):
			armory_open = true
			SfxSynth.play(&"ui_click", 0.02, -3.0)
			return
		if _map_play_act_rect.has_point(pos):
			launch_campaign_act(selected_act_idx + 1)
			return
		if _map_direct_boss_rect.has_point(pos):
			var act_info: Dictionary = CAMPAIGN_ACTS[selected_act_idx]
			CombatStats.pending_campaign_act = 0
			CombatStats.pending_encounter_mode = int(act_info["mode_id"])
			SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
			SfxSynth.play(&"interrupt", 0.03, 1.0)
			_begin_transition("res://scenes/main/arena.tscn")
			return
	elif current_screen == Screen.BOSS_RUSH:
		for i in range(mini(_card_rects.size(), encounters.size())):
			if _card_rects[i].has_point(pos):
				var already_sel := (selected_encounter_idx == i)
				selected_encounter_idx = i
				SfxSynth.play(&"ui_click", 0.02, -2.0)
				if is_double or already_sel:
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


func _toggle_setting_row(idx: int) -> void:
	SfxSynth.play(&"ui_click", 0.02, -2.0)
	match idx:
		0:
			SaveManager.set_setting("bgm_muted", not BgmSynth.muted)
		1:
			SaveManager.set_setting("sfx_muted", not SfxSynth.muted)
		2:
			SaveManager.set_setting("screen_shake_enabled", not SaveManager.is_screen_shake_enabled())
		3:
			SaveManager.set_setting("colorblind_palette", not SaveManager.is_colorblind_palette())
		4:
			SaveManager.set_setting("free_mouse_aim", not bool(SaveManager.get_setting("free_mouse_aim", false)))
		5:
			_toggle_fullscreen()


func _cycle_affixes() -> void:
	CombatStats.cycle_affix_preset()
	SfxSynth.play(&"stagger_break" if not CombatStats.active_affixes.is_empty() else &"ui_click", 0.04, -3.0)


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


func launch_campaign_act(act: int) -> void:
	if not _transition_target.is_empty():
		return
	CombatStats.pending_campaign_act = clampi(act, 1, 5)
	CombatStats.pending_encounter_mode = -1
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"boss_intro", 0.02, 0.5)
	_begin_transition("res://scenes/main/arena.tscn")


func launch_tutorial() -> void:
	if not _transition_target.is_empty():
		return
	CombatStats.pending_campaign_act = 0
	CombatStats.pending_encounter_mode = ArenaController.EncounterMode.TUTORIAL
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"interrupt", 0.03, 0.5)
	_begin_transition("res://scenes/main/arena.tscn")


func launch_training_room() -> void:
	if not _transition_target.is_empty():
		return
	CombatStats.pending_campaign_act = 0
	CombatStats.pending_encounter_mode = ArenaController.EncounterMode.TRAINING_ROOM
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"charge", 0.03, 1.0)
	_begin_transition("res://scenes/main/arena.tscn")


func launch_selected_trial() -> void:
	if encounters.is_empty() or not _transition_target.is_empty():
		return
	var cfg: EncounterConfig = encounters[selected_encounter_idx]
	CombatStats.pending_campaign_act = 0
	CombatStats.pending_encounter_mode = cfg.mode_id
	SaveManager.save_preferences(CombatStats.difficulty_tier, CombatStats.talent_spec)
	SfxSynth.play(&"interrupt", 0.03, 1.0)
	_begin_transition("res://scenes/main/arena.tscn")


func _draw_ornate_panel(rect: Rect2, fill_col: Color, border_col: Color, border_w: float = 1.6, corner_accent: bool = true) -> void:
	draw_rect(Rect2(rect.position + Vector2(3.0, 5.0), rect.size), Color(0.008, 0.012, 0.03, 0.68))
	draw_rect(rect, fill_col)
	draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 1.0, rect.size.x - 2.0, minf(22.0, rect.size.y * 0.34)), Color(1.0, 1.0, 1.0, 0.045))
	draw_rect(rect, border_col, false, border_w)
	draw_rect(rect.grow(-3.0), Color(border_col.r, border_col.g, border_col.b, 0.22), false, 1.0)
	if corner_accent:
		var c := border_col.lightened(0.32)
		var l := 10.0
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


func _draw_embers() -> void:
	for e: Dictionary in _embers:
		var ep: Vector2 = e["pos"]
		var er: float = e["r"]
		var ec: Color = e["col"]
		var tw := 0.4 + 0.6 * sin(_pulse + float(e["phase"]))
		draw_circle(ep, er * 2.4, Color(ec.r, ec.g, ec.b, 0.14 * tw))
		draw_circle(ep, er, Color(ec.r, ec.g, ec.b, 0.72 * tw))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return

	match current_screen:
		Screen.TITLE:
			_draw_title_screen(font)
		Screen.CAMPAIGN_MAP:
			_draw_campaign_map(font)
		Screen.BOSS_RUSH:
			_draw_boss_rush_screen(font)

	if armory_open:
		_draw_armory_modal(font)
	elif settings_open:
		_draw_settings_modal(font)

	if _curtain_alpha > 0.005:
		draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.012, 0.018, 0.04, clampf(_curtain_alpha, 0.0, 1.0)))


func _draw_title_screen(font: Font) -> void:
	# 1. Full-bleed Commercial Key Art (Hero Spellbreaker facing the floating Gothic Sanctum)
	draw_texture_rect(TEX_TITLE_BG, Rect2(0.0, 0.0, 1280.0, 720.0), false)

	# Smooth left-side dark atmospheric gradient so Title Emblem & Vertical Menu pop cleanly without blocking the cathedral/hero!
	for i in range(18):
		var frac := 1.0 - float(i) / 18.0
		var x0 := float(i) * 32.0
		draw_rect(Rect2(x0, 0.0, 34.0, 720.0), Color(0.015, 0.022, 0.048, frac * frac * 0.86))
	draw_rect(Rect2(0.0, 650.0, 1280.0, 70.0), Color(0.012, 0.018, 0.04, 0.76))

	_draw_embers()

	# 2. Sculpted Gothic Title Emblem (Left Column)
	var glow := 0.5 + 0.5 * sin(_pulse)
	draw_string(font, Vector2(76.0, 96.0), "PROJECT SPELLBREAKER", HORIZONTAL_ALIGNMENT_LEFT, -1, 14.5, Color(0.38, 0.92, 1.0, 0.92))
	draw_string(font, Vector2(77.0, 162.0), "断 法 者", HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color(0.01, 0.02, 0.05, 0.95))
	draw_string(font, Vector2(74.0, 159.0), "断 法 者", HORIZONTAL_ALIGNMENT_LEFT, -1, 56, Color(1.0, 0.90, 0.42).lerp(Color(1.0, 0.96, 0.72), glow * 0.35))
	draw_line(Vector2(74.0, 180.0), Vector2(418.0, 180.0), Color(1.0, 0.84, 0.36, 0.72), 1.8)
	draw_line(Vector2(74.0, 180.0), Vector2(215.0, 180.0), Color(0.28, 0.92, 1.0, 0.95), 2.8)
	draw_string(font, Vector2(74.0, 206.0), "横版跑轰动作 × 团本三色断法 · 5 大圣殿章节征途", HORIZONTAL_ALIGNMENT_LEFT, -1, 13.0, Color(0.84, 0.92, 1.0))

	# Active Loadout micro-badge under title
	var diff := DifficultyConfig.get_profile(CombatStats.difficulty_tier)
	var talent := TalentBuild.get_profile(CombatStats.talent_spec)
	draw_string(font, Vector2(74.0, 232.0), "当前配置：[%s] %s · 已通关 %d/5 幕" % [diff["name"], talent["name"], _get_cleared_acts_count()], HORIZONTAL_ALIGNMENT_LEFT, -1, 11.2, Color(0.54, 0.86, 0.98))

	# 3. Clean Vertical Commercial Main Menu
	var tut_done := SaveManager.is_tutorial_completed()
	var items := [
		{"label": "◆  开始圣殿征途", "sub": "5 幕横版卷轴战役地图", "accent": Color(1.0, 0.88, 0.34), "primary": true},
		{"label": "圣殿试炼场", "sub": "单 Boss 练习 · 全 6 战 Boss Rush", "accent": Color(0.32, 0.92, 1.0), "primary": false},
		{"label": "军械库与配装", "sub": "流派 · 双圣物槽 · 难度与大秘境词缀", "accent": Color(0.84, 0.56, 1.0), "primary": false},
		{"label": "3 步新手教学" + ("  ✓" if tut_done else "  (推荐)"), "sub": "零接触掉血 · 青金踢断 · 紫条击晕", "accent": Color(0.36, 0.96, 0.68), "primary": false},
		{"label": "训练木桩房", "sub": "三色木桩自由连招与手感调试", "accent": Color(0.58, 0.84, 1.0), "primary": false},
		{"label": "系统设置", "sub": "音乐音效 · 画面震动 · 瞄准与全屏", "accent": Color(0.76, 0.82, 0.92), "primary": false},
	]
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var ht: float = _hover_title[i]
		var base_r: Rect2 = _title_btn_rects[i]
		var r := Rect2(base_r.position + Vector2(ht * 10.0, 0.0), base_r.size)
		var ac: Color = it["accent"]
		var is_p: bool = bool(it["primary"])
		var fill := Color(ac.r * 0.18, ac.g * 0.18, ac.b * 0.22, lerpf(0.76, 0.95, ht)) if is_p else Color(0.035, 0.052, 0.10, lerpf(0.72, 0.92, ht))
		var b_col := ac if (ht > 0.1 or is_p) else Color(0.32, 0.42, 0.60, 0.62)
		_draw_ornate_panel(r, fill, b_col, 2.2 if (is_p or ht > 0.2) else 1.3, ht > 0.2 or is_p)
		if ht > 0.15:
			draw_rect(Rect2(r.position.x, r.position.y + 4.0, 4.0, r.size.y - 8.0), ac)
		draw_string(font, r.position + Vector2(16.0, 22.0), str(it["label"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24.0, 14.5 if is_p else 13.5, ac if (is_p or ht > 0.2) else Color.WHITE)
		draw_string(font, r.position + Vector2(16.0, 39.0), str(it["sub"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 24.0, 9.8, Color(0.74, 0.84, 0.96))

	# 4. Crisp Minimalist Footer Strip
	draw_string(font, Vector2(74.0, 692.0), "PROJECT SPELLBREAKER v2.2  ·  上下键 / 鼠标选择 · Enter 确认 · F11 全屏", HORIZONTAL_ALIGNMENT_LEFT, 720.0, 11.0, Color(0.72, 0.82, 0.94))
	draw_string(font, Vector2(880.0, 692.0), "累计通关 %d 次" % SaveManager.get_total_clears(), HORIZONTAL_ALIGNMENT_RIGHT, 344.0, 11.5, Color(0.42, 0.96, 0.78))


func _draw_top_nav_bar(font: Font, title_text: String) -> void:
	var mpos := get_local_mouse_position()
	draw_rect(Rect2(0.0, 0.0, 1280.0, 72.0), Color(0.02, 0.03, 0.07, 0.84))
	draw_line(Vector2(0.0, 72.0), Vector2(1280.0, 72.0), Color(1.0, 0.84, 0.36, 0.42), 1.5)

	var tabs := [
		["title", "← 标题封面", current_screen == Screen.TITLE, Color(0.76, 0.84, 0.95)],
		["map", "◆ 圣殿战役地图", current_screen == Screen.CAMPAIGN_MAP, Color(1.0, 0.88, 0.34)],
		["boss_rush", "圣殿试炼场", current_screen == Screen.BOSS_RUSH, Color(0.32, 0.92, 1.0)],
		["armory", "军械库与配装", armory_open, Color(0.84, 0.56, 1.0)],
		["settings", "系统设置", settings_open, Color(0.74, 0.86, 0.98)],
	]
	for t in tabs:
		var r: Rect2 = _nav_rects[t[0]]
		var active: bool = bool(t[2])
		var hov := r.has_point(mpos) and not armory_open and not settings_open
		var col: Color = t[3]
		var bg := Color(col.r * 0.22, col.g * 0.22, col.b * 0.28, 0.94) if active else Color(0.045, 0.068, 0.13, 0.92 if hov else 0.80)
		_draw_ornate_panel(r, bg, col if (active or hov) else Color(0.30, 0.38, 0.54, 0.65), 2.0 if active else 1.2, active or hov)
		draw_string(font, r.position + Vector2(0.0, 24.0), str(t[1]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12.2, col if (active or hov) else Color(0.86, 0.92, 0.98))

	draw_string(font, Vector2(515.0, 44.0), title_text, HORIZONTAL_ALIGNMENT_CENTER, 360.0, 15.5, Color(1.0, 0.92, 0.62))


func _draw_campaign_map(font: Font) -> void:
	var mpos := get_local_mouse_position()
	# 1. Full-bleed Painterly Gothic Citadel Cross-Section World Map!
	draw_texture_rect(TEX_WORLD_MAP_BG, Rect2(0.0, 0.0, 1280.0, 720.0), false)
	draw_rect(Rect2(0.0, 526.0, 1280.0, 194.0), Color(0.015, 0.022, 0.052, 0.88))
	draw_line(Vector2(0.0, 526.0), Vector2(1280.0, 526.0), Color(1.0, 0.84, 0.36, 0.55), 1.8)
	_draw_embers()
	_draw_top_nav_bar(font, "圣殿五幕战役地图  //  %d / 5 已通关" % _get_cleared_acts_count())

	# 2. Glowing Runic Route Paths connecting Acts I -> II -> III -> IV -> V
	for i in range(CAMPAIGN_ACTS.size() - 1):
		var a: Vector2 = CAMPAIGN_ACTS[i]["pos"]
		var b: Vector2 = CAMPAIGN_ACTS[i + 1]["pos"]
		var rec := SaveManager.get_record(str(CAMPAIGN_ACTS[i]["key"]), CombatStats.difficulty_tier)
		var lit := bool(rec.get("cleared", false))
		var r_col := Color(1.0, 0.88, 0.36) if lit else Color(0.36, 0.82, 1.0, 0.55)
		draw_line(a, b, Color(r_col.r, r_col.g, r_col.b, 0.24), 8.0, true)
		draw_line(a, b, Color(r_col.r, r_col.g, r_col.b, 0.85 if lit else 0.55), 2.5, true)
		# Animated traveling light pulse along active path
		var frac := fmod(_pulse * 0.22 + float(i) * 0.2, 1.0)
		var dot := a.lerp(b, frac)
		draw_circle(dot, 4.5, Color(r_col.r, r_col.g, r_col.b, 0.85))

	# 3. 5 Interactive Chapter Portrait Medallion Nodes positioned over each Citadel Wing
	for i in range(CAMPAIGN_ACTS.size()):
		var act_info: Dictionary = CAMPAIGN_ACTS[i]
		var center: Vector2 = act_info["pos"]
		var col: Color = act_info["color"]
		var selected := (selected_act_idx == i)
		var hovered := (_map_node_rects[i].has_point(mpos) and not armory_open and not settings_open)
		var rec := SaveManager.get_record(str(act_info["key"]), CombatStats.difficulty_tier)
		var cleared := bool(rec.get("cleared", false))
		var grade := str(rec.get("best_grade", ""))

		var radius := 38.0 if selected else (35.0 if hovered else 31.0)
		var pulse_r := radius + 8.0 + 4.0 * sin(_pulse * 1.4 + float(i))
		if selected:
			draw_circle(center, pulse_r + 6.0, Color(col.r, col.g, col.b, 0.22))
			draw_arc(center, pulse_r, 0.0, TAU, 36, Color(1.0, 0.90, 0.42, 0.88), 2.4)

		# Framed square-cut portrait medallion with ornate gothic border
		var p_sz := radius * 1.72
		var p_rect := Rect2(center - Vector2(p_sz * 0.5, p_sz * 0.5), Vector2(p_sz, p_sz))
		draw_rect(p_rect.grow(5.0), Color(0.02, 0.03, 0.07, 0.94))
		var pidx: int = int(act_info["portrait_idx"])
		if pidx < _portraits.size() and _portraits[pidx] != null:
			draw_texture_rect(_portraits[pidx], p_rect, false)
		draw_rect(p_rect.grow(3.0), col if (selected or hovered) else Color(0.45, 0.56, 0.74, 0.88), false, 2.6 if selected else 1.8)

		# Roman Numeral Crest above node
		var tag_r := Rect2(center.x - 24.0, p_rect.position.y - 20.0, 48.0, 18.0)
		draw_rect(tag_r, Color(0.03, 0.05, 0.11, 0.94))
		draw_rect(tag_r, col, false, 1.4)
		draw_string(font, tag_r.position + Vector2(0.0, 13.5), "ACT " + str(act_info["roman"]), HORIZONTAL_ALIGNMENT_CENTER, tag_r.size.x, 9.8, col)

		# Grade Seal top-right if cleared
		if cleared and not grade.is_empty():
			var gr := Rect2(p_rect.end.x - 10.0, p_rect.position.y - 10.0, 24.0, 24.0)
			var gc := _grade_color(grade)
			draw_rect(gr, Color(0.02, 0.04, 0.09, 0.96))
			draw_rect(gr, gc, false, 1.8)
			draw_string(font, gr.position + Vector2(0.0, 17.5), grade, HORIZONTAL_ALIGNMENT_CENTER, gr.size.x, 13.5, gc)

		# Chapter Name Pill below node
		var lbl_r := Rect2(center.x - 74.0, p_rect.end.y + 6.0, 148.0, 22.0)
		draw_rect(lbl_r, Color(0.02, 0.035, 0.08, 0.90))
		draw_rect(lbl_r, Color(col.r, col.g, col.b, 0.75 if selected else 0.35), false, 1.2)
		draw_string(font, lbl_r.position + Vector2(0.0, 15.5), str(act_info["name"]), HORIZONTAL_ALIGNMENT_CENTER, lbl_r.size.x, 10.8, Color.WHITE if selected else Color(0.84, 0.90, 0.98))

	# 4. Bottom Chapter Dossier Bar (clean, uncluttered, commercial RPG style)
	var sel: Dictionary = CAMPAIGN_ACTS[selected_act_idx]
	var sel_col: Color = sel["color"]
	var sel_pidx: int = int(sel["portrait_idx"])
	var port_box := Rect2(44.0, 544.0, 124.0, 124.0)
	_draw_ornate_panel(port_box.grow(4.0), Color(0.03, 0.045, 0.09, 0.96), sel_col, 2.2, true)
	if sel_pidx < _portraits.size() and _portraits[sel_pidx] != null:
		draw_texture_rect(_portraits[sel_pidx], port_box, false)

	draw_string(font, Vector2(186.0, 566.0), "%s   ·   关底 Boss：%s" % [sel["name"], sel["boss"]], HORIZONTAL_ALIGNMENT_LEFT, 650.0, 18.0, Color(1.0, 0.92, 0.52))
	draw_string(font, Vector2(186.0, 592.0), str(sel["lore"]), HORIZONTAL_ALIGNMENT_LEFT, 654.0, 11.8, Color(0.84, 0.90, 0.98))
	draw_string(font, Vector2(186.0, 620.0), "章节特色：%s" % str(sel["mechanics"]), HORIZONTAL_ALIGNMENT_LEFT, 654.0, 11.4, sel_col)

	var rec_cur := SaveManager.get_record(str(sel["key"]), CombatStats.difficulty_tier)
	var rec_txt := "最快 %.1fs  ·  最佳评级 %s  ·  DPS %.1f" % [float(rec_cur.get("best_time", 0.0)), str(rec_cur.get("best_grade", "-")), float(rec_cur.get("best_dps", 0.0))] if bool(rec_cur.get("cleared", false)) else "尚未征服本幕 — 穿越长廊小怪群、圣殿回血泉与 Boss 雾门!"
	draw_string(font, Vector2(186.0, 652.0), rec_txt, HORIZONTAL_ALIGNMENT_LEFT, 654.0, 11.2, Color(0.45, 0.96, 0.78) if bool(rec_cur.get("cleared", false)) else Color(0.68, 0.78, 0.92))

	# Right Action Cluster: Quick Armory Pill + Enter Full Campaign Act + Direct Boss Practice
	var diff := DifficultyConfig.get_profile(CombatStats.difficulty_tier)
	var talent := TalentBuild.get_profile(CombatStats.talent_spec)
	var relics := CombatStats.get_equipped_relic_data()
	var r_lbl := ("%s+%s" % [relics[0].short_name, relics[1].short_name]) if relics.size() >= 2 else ""
	var arm_hov := _map_armory_pill_rect.has_point(mpos) and not armory_open and not settings_open
	_draw_ornate_panel(_map_armory_pill_rect, Color(0.06, 0.09, 0.17, 0.95 if arm_hov else 0.86), Color(0.84, 0.56, 1.0, 0.85), 1.5, true)
	draw_string(font, _map_armory_pill_rect.position + Vector2(12.0, 24.0), "配装：[%s] %s · %s（点击修改）" % [diff["name"], talent["short"], r_lbl], HORIZONTAL_ALIGNMENT_LEFT, _map_armory_pill_rect.size.x - 24.0, 10.6, Color(0.92, 0.88, 1.0))

	var play_hov := _map_play_act_rect.has_point(mpos) and not armory_open and not settings_open
	var glow := 0.5 + 0.5 * sin(_pulse)
	var play_col := sel_col.lerp(Color(1.0, 0.90, 0.38), glow * 0.45)
	_draw_ornate_panel(_map_play_act_rect, Color(play_col.r * 0.26, play_col.g * 0.26, play_col.b * 0.30, 0.98 if play_hov else 0.90), play_col, 2.6, true)
	draw_string(font, _map_play_act_rect.position + Vector2(0.0, 29.0), "◆ 踏入本幕征途 [Enter]", HORIZONTAL_ALIGNMENT_CENTER, _map_play_act_rect.size.x, 13.5, Color.WHITE)

	var dir_hov := _map_direct_boss_rect.has_point(mpos) and not armory_open and not settings_open
	_draw_ornate_panel(_map_direct_boss_rect, Color(0.07, 0.11, 0.20, 0.95 if dir_hov else 0.86), Color(0.42, 0.88, 1.0), 1.6, true)
	draw_string(font, _map_direct_boss_rect.position + Vector2(0.0, 29.0), "直面关底 Boss", HORIZONTAL_ALIGNMENT_CENTER, _map_direct_boss_rect.size.x, 12.2, Color(0.80, 0.94, 1.0))

	draw_string(font, Vector2(44.0, 700.0), "点击圣殿节点或按 1-5 选择章节 · 双击/Enter 开启横版推进关卡 · Tab 难度 · B 流派 · Esc 返回封面", HORIZONTAL_ALIGNMENT_CENTER, 1192.0, 10.6, Color(0.68, 0.78, 0.92))


func _draw_boss_rush_screen(font: Font) -> void:
	var mpos := get_local_mouse_position()
	draw_texture_rect(TEX_LOBBY_BG, Rect2(0.0, 0.0, 1280.0, 720.0), false)
	_draw_embers()
	_draw_top_nav_bar(font, "圣殿试炼场  //  单 Boss 练习与全连战")

	# Compact Active Build Summary Ribbon
	var diff := DifficultyConfig.get_profile(CombatStats.difficulty_tier)
	var talent := TalentBuild.get_profile(CombatStats.talent_spec)
	var af_lbl := CombatStats.get_affix_preset_label()
	var strip := Rect2(56.0, 86.0, 1168.0, 34.0)
	_draw_ornate_panel(strip, Color(0.04, 0.06, 0.12, 0.88), Color(0.38, 0.72, 0.94, 0.55), 1.2, false)
	draw_string(font, strip.position + Vector2(14.0, 22.0), "当前难度：[%s]   ·   流派：%s   ·   %s   ·   点击右上「军械库与配装」调整配置" % [diff["name"], talent["name"], af_lbl], HORIZONTAL_ALIGNMENT_LEFT, strip.size.x - 28.0, 11.2, Color(0.84, 0.92, 1.0))

	# 4+3 Encounter Cards with Full-Bleed Illustrated Portraits
	var is_mythic := CombatStats.difficulty_tier == DifficultyConfig.Tier.MYTHIC
	for i in range(mini(encounters.size(), _card_rects.size())):
		var cfg: EncounterConfig = encounters[i]
		var hov_t: float = _card_hover[i] if i < _card_hover.size() else 0.0
		var rect := Rect2(_card_rects[i].position + Vector2(0.0, -4.0 * hov_t), _card_rects[i].size)
		var selected := (selected_encounter_idx == i)
		var accent := cfg.accent_color
		var rec := SaveManager.get_record(cfg.encounter_key, CombatStats.difficulty_tier)

		var card_bg := Color(0.065, 0.10, 0.18, 0.95) if selected else Color(0.038, 0.056, 0.11, lerpf(0.86, 0.94, hov_t))
		var b_col := accent if selected else Color(0.28, 0.36, 0.54, 0.78).lerp(accent.darkened(0.15), hov_t)
		_draw_ornate_panel(rect, card_bg, b_col, 2.6 if selected else lerpf(1.4, 2.0, hov_t), selected or hov_t > 0.1)

		var p_sz := 74.0 if rect.size.x < 320.0 else 92.0
		var port_rect := Rect2(rect.position + Vector2(12.0, 14.0), Vector2(p_sz, p_sz))
		if i < _portraits.size() and _portraits[i] != null:
			draw_texture_rect(_portraits[i], port_rect, false)
		draw_rect(port_rect, accent if selected else Color(0.45, 0.55, 0.72, 0.8), false, 2.0)

		var tx := port_rect.end.x + 12.0
		var tw := rect.end.x - tx - 12.0
		var is_narrow := rect.size.x < 320.0
		draw_string(font, Vector2(tx, rect.position.y + 28.0), "[%d] %s" % [i + 1, cfg.tag], HORIZONTAL_ALIGNMENT_LEFT, tw - 48.0, 10.5, accent)
		draw_string(font, Vector2(tx, rect.position.y + 56.0), cfg.title, HORIZONTAL_ALIGNMENT_LEFT, tw - 48.0 if not is_narrow else tw, 14.2 if is_narrow else 16.0, Color.WHITE)
		var mech_y := rect.position.y + 136.0
		if is_narrow:
			draw_multiline_string(font, Vector2(rect.position.x + 14.0, rect.position.y + 106.0), cfg.description, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.0, 2, Color(0.80, 0.86, 0.96))
			mech_y = rect.position.y + 146.0
		else:
			draw_multiline_string(font, Vector2(tx, rect.position.y + 82.0), cfg.description, HORIZONTAL_ALIGNMENT_LEFT, tw, 10.6, 2, Color(0.80, 0.86, 0.96))
			mech_y = rect.position.y + 136.0

		if is_mythic and not cfg.mythic_note.is_empty():
			draw_string(font, Vector2(rect.position.x + 14.0, mech_y), cfg.mythic_note, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.0, Color(0.92, 0.50, 1.0))
		elif not cfg.mechanic_tags.is_empty():
			draw_string(font, Vector2(rect.position.x + 14.0, mech_y), "机制：" + " · ".join(cfg.mechanic_tags), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.0, Color(0.58, 0.80, 0.98))

		var badge_rect := Rect2(rect.end.x - 52.0, rect.position.y + 12.0, 40.0, 34.0)
		var cleared := bool(rec.get("cleared", false))
		var grade := str(rec.get("best_grade", "-"))
		var grade_col := _grade_color(grade) if cleared else Color(0.38, 0.44, 0.56)
		draw_rect(badge_rect, Color(0.03, 0.05, 0.10, 0.95))
		draw_rect(badge_rect, grade_col, false, 1.8)
		draw_string(font, badge_rect.position + Vector2(0.0, 24.0), grade if cleared else "--", HORIZONTAL_ALIGNMENT_CENTER, badge_rect.size.x, 16, grade_col)

		var rec_y := rect.end.y - 46.0
		draw_line(Vector2(rect.position.x + 12.0, rec_y - 10.0), Vector2(rect.end.x - 12.0, rec_y - 10.0), Color(0.28, 0.38, 0.56, 0.65), 1.0)
		if cleared:
			var rec_line := "最快 %.1fs | DPS %.1f | %d次" % [float(rec.get("best_time", 0.0)), float(rec.get("best_dps", 0.0)), int(rec.get("clears", 1))]
			draw_string(font, Vector2(rect.position.x + 14.0, rec_y + 10.0), rec_line, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.4, Color(0.45, 0.94, 1.0))
			var sub_r := "★ 零受击无伤徽章已达成" if bool(rec.get("no_hit_cleared", false)) else ("最佳流派：%s" % str(rec.get("best_talent_name", "")))
			draw_string(font, Vector2(rect.position.x + 14.0, rec_y + 30.0), sub_r, HORIZONTAL_ALIGNMENT_LEFT, -1, 10.2, Color(1.0, 0.88, 0.32) if bool(rec.get("no_hit_cleared", false)) else Color(0.72, 0.80, 0.92))
		else:
			draw_string(font, Vector2(rect.position.x + 14.0, rec_y + 18.0), "未通关 — 选中按 Enter 或双击直接开战", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 10.4, Color(0.58, 0.68, 0.82))

	# Bottom CTA Strip
	var tut_done := SaveManager.is_tutorial_completed()
	var tut_col := Color(0.38, 0.94, 0.64) if tut_done else Color(1.0, 0.86, 0.28)
	_draw_ornate_panel(_tutorial_btn_rect, Color(tut_col.r * 0.16, tut_col.g * 0.16, tut_col.b * 0.18, 0.92 if _tutorial_btn_rect.has_point(mpos) else 0.84), tut_col, 2.0, true)
	draw_string(font, _tutorial_btn_rect.position + Vector2(0.0, 30.0), "新手教学 [T]  (已完成 ✓)" if tut_done else "★ 3 步新手教学 [T]", HORIZONTAL_ALIGNMENT_CENTER, _tutorial_btn_rect.size.x, 13.5, tut_col)

	var glow := 0.5 + 0.5 * sin(_pulse)
	var btn_col := Color(0.24, 0.88, 1.0).lerp(Color(1.0, 0.86, 0.32), glow * 0.45)
	_draw_ornate_panel(_start_btn_rect, Color(btn_col.r * 0.24, btn_col.g * 0.24, btn_col.b * 0.28, 0.96 if _start_btn_rect.has_point(mpos) else 0.88), btn_col, 2.6, true)
	var sel_title := encounters[selected_encounter_idx].title if not encounters.is_empty() else ""
	draw_string(font, _start_btn_rect.position + Vector2(0.0, 30.0), "◆ 进入试炼：%s  [Enter]" % sel_title, HORIZONTAL_ALIGNMENT_CENTER, _start_btn_rect.size.x, 14.5, Color.WHITE)

	_draw_ornate_panel(_training_btn_rect, Color(0.07, 0.13, 0.22, 0.94 if _training_btn_rect.has_point(mpos) else 0.86), Color(0.45, 0.92, 1.0), 1.8, true)
	draw_string(font, _training_btn_rect.position + Vector2(0.0, 30.0), "训练木桩房  [0]", HORIZONTAL_ALIGNMENT_CENTER, _training_btn_rect.size.x, 13.8, Color(0.45, 0.92, 1.0))

	draw_string(font, Vector2(56.0, 696.0), "1-7 快速选关  ·  双击卡片直战  ·  Esc 返回封面", HORIZONTAL_ALIGNMENT_CENTER, 1168.0, 10.8, Color(0.68, 0.78, 0.92))


func _draw_armory_modal(font: Font) -> void:
	var mpos := get_local_mouse_position()
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.015, 0.04, 0.74))
	var box := Rect2(220.0, 108.0, 840.0, 480.0)
	_draw_ornate_panel(box, Color(0.035, 0.052, 0.105, 0.98), Color(0.84, 0.58, 1.0), 2.4, true)
	draw_string(font, Vector2(260.0, 148.0), "军械库与配装  //  ARMORY & LOADOUT", HORIZONTAL_ALIGNMENT_LEFT, 560.0, 20.0, Color(1.0, 0.90, 0.42))
	_modal_close_rect = Rect2(944.0, 120.0, 88.0, 34.0)
	_draw_ornate_panel(_modal_close_rect, Color(0.12, 0.08, 0.14, 0.95 if _modal_close_rect.has_point(mpos) else 0.85), Color(1.0, 0.78, 0.36), 1.5, true)
	draw_string(font, _modal_close_rect.position + Vector2(0.0, 22.0), "完成 [Esc]", HORIZONTAL_ALIGNMENT_CENTER, _modal_close_rect.size.x, 11.5, Color(1.0, 0.90, 0.52))
	draw_line(Vector2(260.0, 166.0), Vector2(1020.0, 166.0), Color(0.84, 0.58, 1.0, 0.42), 1.2)

	draw_string(font, Vector2(260.0, 188.0), "1. 试炼难度 [Tab]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12.0, Color(0.76, 0.86, 0.98))
	for i in range(3):
		var prof := DifficultyConfig.get_profile(i)
		var rect: Rect2 = _diff_rects[i]
		var active := (CombatStats.difficulty_tier == i)
		var col: Color = prof["color"]
		_draw_ornate_panel(rect, Color(col.r * 0.24, col.g * 0.24, col.b * 0.28, 0.94) if active else Color(0.05, 0.075, 0.14, 0.88), col if active else Color(0.32, 0.40, 0.56, 0.72), 2.2 if active else 1.2, active)
		draw_string(font, rect.position + Vector2(0.0, 24.0), str(prof["name"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14.5, col if active else Color.WHITE)
		draw_string(font, rect.position + Vector2(0.0, 44.0), "HP %.1fx · 读条 %.2fx" % [prof["hp_mult"], prof["cast_speed_mult"]], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 10.5, Color(0.80, 0.88, 0.98))

	draw_string(font, Vector2(260.0, 279.0), "2. 战斗流派专精 [B]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12.0, Color(0.76, 0.86, 0.98))
	for i in range(3):
		var tprof := TalentBuild.get_profile(i)
		var rect: Rect2 = _talent_rects[i]
		var active := (CombatStats.talent_spec == i)
		var col: Color = tprof["color"]
		_draw_ornate_panel(rect, Color(col.r * 0.22, col.g * 0.22, col.b * 0.28, 0.94) if active else Color(0.05, 0.075, 0.14, 0.88), col if active else Color(0.32, 0.40, 0.56, 0.72), 2.2 if active else 1.2, active)
		draw_string(font, rect.position + Vector2(0.0, 25.0), str(tprof["name"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 14.0, col if active else Color.WHITE)
		draw_string(font, rect.position + Vector2(8.0, 49.0), str(tprof["summary"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 16.0, 10.0, Color(0.82, 0.88, 0.98))

	draw_string(font, Vector2(260.0, 383.0), "3. 双圣物槽（点击切换）[Q / E]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12.0, Color(0.76, 0.86, 0.98))
	var equipped := CombatStats.get_equipped_relic_data()
	var slot_keys := ["Q", "E"]
	for i in range(2):
		var rect: Rect2 = _relic_rects[i]
		var relic: RelicData = equipped[i] if i < equipped.size() else null
		var col := relic.accent_color if relic != null else Color(0.45, 0.55, 0.72)
		_draw_ornate_panel(rect, Color(col.r * 0.15, col.g * 0.15, col.b * 0.20, 0.94 if rect.has_point(mpos) else 0.86), col, 1.8, true)
		draw_string(font, rect.position + Vector2(16.0, 26.0), "◆ 圣物槽 %d [%s]：%s" % [i + 1, slot_keys[i], relic.display_name if relic != null else "空"], HORIZONTAL_ALIGNMENT_LEFT, 270.0, 12.5, col)
		draw_string(font, rect.position + Vector2(290.0, 26.0), relic.description if relic != null else "点击切换圣物", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 306.0, 11.5, Color(0.88, 0.94, 1.0))

	var has_af := not CombatStats.active_affixes.is_empty()
	var af_col := Color(1.0, 0.62, 0.22) if has_af else Color(0.46, 0.78, 0.96)
	_draw_ornate_panel(_affix_btn_rect, Color(0.18, 0.09, 0.04, 0.94) if has_af else Color(0.05, 0.08, 0.16, 0.90), af_col, 1.8, true)
	draw_string(font, _affix_btn_rect.position + Vector2(0.0, 27.0), "[V] " + CombatStats.get_affix_preset_label() + "（点击切换大秘境词缀）", HORIZONTAL_ALIGNMENT_CENTER, _affix_btn_rect.size.x, 12.2, Color(1.0, 0.90, 0.44) if has_af else Color(0.84, 0.92, 1.0))


func _draw_settings_modal(font: Font) -> void:
	var mpos := get_local_mouse_position()
	draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.01, 0.015, 0.04, 0.74))
	var box := Rect2(290.0, 108.0, 700.0, 470.0)
	_draw_ornate_panel(box, Color(0.035, 0.052, 0.105, 0.98), Color(0.36, 0.88, 1.0), 2.4, true)
	draw_string(font, Vector2(340.0, 148.0), "系统设置  //  SYSTEM SETTINGS", HORIZONTAL_ALIGNMENT_LEFT, 480.0, 20.0, Color(1.0, 0.90, 0.42))
	var close_r := Rect2(876.0, 120.0, 88.0, 34.0)
	_modal_close_rect = close_r
	_draw_ornate_panel(close_r, Color(0.12, 0.08, 0.14, 0.95 if close_r.has_point(mpos) else 0.85), Color(1.0, 0.78, 0.36), 1.5, true)
	draw_string(font, close_r.position + Vector2(0.0, 22.0), "关闭 [Esc]", HORIZONTAL_ALIGNMENT_CENTER, close_r.size.x, 11.5, Color(1.0, 0.90, 0.52))
	draw_line(Vector2(340.0, 166.0), Vector2(940.0, 166.0), Color(0.36, 0.88, 1.0, 0.42), 1.2)

	var is_fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	var rows := [
		["动态哥特 BGM 音乐 [M]", not BgmSynth.muted],
		["战斗打击与 Foley 音效", not SfxSynth.muted],
		["镜头震动与冲击特效", SaveManager.is_screen_shake_enabled()],
		["色盲友好配色（Okabe-Ito）", SaveManager.is_colorblind_palette()],
		["360° 鼠标自由瞄准（关=经典8向）", bool(SaveManager.get_setting("free_mouse_aim", false))],
		["全屏显示 [F11]", is_fs],
	]
	for i in range(rows.size()):
		var r: Rect2 = _settings_row_rects[i]
		var on: bool = bool(rows[i][1])
		var hov := r.has_point(mpos)
		var col := Color(0.35, 0.96, 0.70) if on else Color(0.46, 0.54, 0.68)
		_draw_ornate_panel(r, Color(0.055, 0.085, 0.16, 0.94 if hov else 0.84), col if (on or hov) else Color(0.28, 0.36, 0.52, 0.65), 1.5, hov)
		draw_string(font, r.position + Vector2(18.0, 29.0), str(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, 420.0, 13.0, Color.WHITE)
		var pill := Rect2(r.end.x - 102.0, r.position.y + 9.0, 84.0, 28.0)
		draw_rect(pill, Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.95))
		draw_rect(pill, col, false, 1.5)
		draw_string(font, pill.position + Vector2(0.0, 19.0), "开启 ON" if on else "关闭 OFF", HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 11.5, col)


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
