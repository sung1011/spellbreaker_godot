class_name CombatHUD
extends CanvasLayer
## Immersive Action-RPG Combat HUD (Project Spellbreaker v2.0)
## - Sculpted Player cluster with ready-flash skill medallions, Overcharged Rail-Shot strip & low-HP pulse
## - Top-center Campaign Corridor Progress Bar (Act title, Shrine & Boss Fog Gate milestones, mob counter)
## - Ornate Boss Raid Frame with Boss Portrait Medallion, phase diamonds & shimmering Master Cast Bar
## - WoW DBM-style Live Raid Alerts + peripheral directional threat chevrons around player
## - Cinematic non-blocking Boss Entrance / Phase Shift Ribbons + smooth scene fade-in curtain
## - Clickable Victory/Death modal with animated S/A/B/C Grade Stamp Slam, Next-Act button & WarcraftLogs Recap

signal banner_restart_requested()
signal banner_lobby_requested()
signal banner_next_act_requested()

const PORTRAIT_MAP := {
	"VoidWeaverBoss": preload("res://assets/portraits/portrait_02_void_weaver.png"),
	"InquisitorVaelkBoss": preload("res://assets/portraits/portrait_03_vaelk.png"),
	"FlamecallerRaggBoss": preload("res://assets/portraits/portrait_04_ragg.png"),
	"TwinArcanistsBoss": preload("res://assets/portraits/portrait_05_twins.png"),
	"ArchonSingularityBoss": preload("res://assets/portraits/portrait_06_archon.png"),
	"ArcaneSentinel": preload("res://assets/portraits/portrait_01_elite.png"),
}

var _player: PlayerController = null
var _boss: EnemyBase = null
var _boss_portrait: Texture2D = null
var _mode_label: String = "连战试炼"
var _banner_title: String = ""
var _banner_sub: String = ""
var _banner_age: float = 0.0
var _banner_can_next_act: bool = false
var _stamp_played: bool = false
var _banner_next_rect: Rect2 = Rect2()
var _banner_retry_rect: Rect2 = Rect2()
var _banner_lobby_rect: Rect2 = Rect2()
var _canvas: Control = null

var _campaign_bar_active: bool = false
var _campaign_title: String = ""
var _campaign_progress: float = 0.0
var _campaign_mobs: int = 0
var _campaign_shrine_done: bool = false

var _player_hp_trail: float = 1.0
var _boss_hp_trail: float = 1.0
var _ui_time: float = 0.0
var _curtain_alpha: float = 1.0
var _flash_color: Color = Color.TRANSPARENT
var _flash_timer: float = 0.0
var _flash_duration: float = 0.2

var _ribbon_title: String = ""
var _ribbon_sub: String = ""
var _ribbon_col: Color = Color(0.32, 0.92, 1.0)
var _ribbon_timer: float = 0.0
var _ribbon_duration: float = 1.8

var _prev_kick_ready: bool = true
var _prev_spell_ready: bool = true
var _kick_ready_flash: float = 0.0
var _spell_ready_flash: float = 0.0

var help_overlay_open: bool = false
var _intro_hint_timer: float = 4.2


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)

	GameEvents.boss_registered.connect(_on_boss_registered)
	GameEvents.boss_unregistered.connect(_on_boss_unregistered)
	GameEvents.screen_flash_requested.connect(_on_screen_flash_requested)


func _input(event: InputEvent) -> void:
	if _banner_title.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mpos := (event as InputEventMouseButton).position
		if _banner_can_next_act and _banner_next_rect.has_point(mpos):
			SfxSynth.play(&"ui_click", 0.02, -1.0)
			banner_next_act_requested.emit()
			get_viewport().set_input_as_handled()
		elif _banner_retry_rect.has_point(mpos):
			SfxSynth.play(&"ui_click", 0.02, -2.0)
			banner_restart_requested.emit()
			get_viewport().set_input_as_handled()
		elif _banner_lobby_rect.has_point(mpos):
			SfxSynth.play(&"ui_click", 0.02, -2.0)
			banner_lobby_requested.emit()
			get_viewport().set_input_as_handled()


func toggle_help_overlay() -> void:
	help_overlay_open = not help_overlay_open
	SfxSynth.play(&"ui_click", 0.02, -4.0)
	if _canvas != null:
		_canvas.queue_redraw()


func show_cinematic_ribbon(title: String, subtitle: String, accent_col: Color, duration: float = 1.9) -> void:
	_ribbon_title = title
	_ribbon_sub = subtitle
	_ribbon_col = accent_col
	_ribbon_duration = maxf(0.4, duration)
	_ribbon_timer = _ribbon_duration


func _on_screen_flash_requested(color: Color, duration: float) -> void:
	_flash_color = color
	_flash_duration = maxf(0.05, duration)
	_flash_timer = _flash_duration


func bind_player(player: PlayerController) -> void:
	_player = player
	if _player != null:
		_player_hp_trail = _player.health.get_ratio()


func set_mode_label(label: String) -> void:
	_mode_label = label


func set_campaign_progress(active: bool, title: String, progress: float, mobs_remaining: int, shrine_done: bool) -> void:
	_campaign_bar_active = active
	_campaign_title = title
	_campaign_progress = clampf(progress, 0.0, 1.0)
	_campaign_mobs = maxi(0, mobs_remaining)
	_campaign_shrine_done = shrine_done


func show_banner(title: String, subtitle: String, can_next_act: bool = false) -> void:
	_banner_title = title
	_banner_sub = subtitle
	_banner_age = 0.0
	_banner_can_next_act = can_next_act
	_stamp_played = false


func has_next_act_banner() -> bool:
	return (not _banner_title.is_empty()) and _banner_can_next_act


func clear_banner() -> void:
	_banner_title = ""
	_banner_sub = ""
	_banner_age = 0.0
	_banner_can_next_act = false
	_stamp_played = false
	_banner_next_rect = Rect2()
	_banner_retry_rect = Rect2()
	_banner_lobby_rect = Rect2()


func _process(delta: float) -> void:
	_ui_time += delta
	if _curtain_alpha > 0.0:
		_curtain_alpha = maxf(0.0, _curtain_alpha - delta * 3.1)
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _ribbon_timer > 0.0:
		_ribbon_timer = maxf(0.0, _ribbon_timer - delta)
	if _intro_hint_timer > 0.0:
		_intro_hint_timer = maxf(0.0, _intro_hint_timer - delta)
	if _kick_ready_flash > 0.0:
		_kick_ready_flash = maxf(0.0, _kick_ready_flash - delta * 2.2)
	if _spell_ready_flash > 0.0:
		_spell_ready_flash = maxf(0.0, _spell_ready_flash - delta * 2.2)

	if not _banner_title.is_empty():
		_banner_age += delta
		if not _stamp_played and _banner_age >= 0.24 and not _banner_title.contains("阵亡"):
			_stamp_played = true
			SfxSynth.play(&"grade_stamp", 0.02, 1.5)

	if _player != null and is_instance_valid(_player):
		var pr := _player.health.get_ratio()
		_player_hp_trail = move_toward(_player_hp_trail, pr, delta * 0.45) if pr < _player_hp_trail else pr
		var cds := _player.get_cooldown_state()
		var k_ready := float(cds["kick_cd"]) <= 0.0
		var s_ready := float(cds["spell_cd"]) <= 0.0
		if k_ready and not _prev_kick_ready:
			_kick_ready_flash = 1.0
			SfxSynth.play(&"skill_ready", 0.02, -4.0)
		if s_ready and not _prev_spell_ready:
			_spell_ready_flash = 1.0
			SfxSynth.play(&"skill_ready", 0.02, -3.0)
		_prev_kick_ready = k_ready
		_prev_spell_ready = s_ready

	if _boss != null and is_instance_valid(_boss):
		var br := _boss.health.get_ratio()
		_boss_hp_trail = move_toward(_boss_hp_trail, br, delta * 0.35) if br < _boss_hp_trail else br

	if _canvas != null:
		_canvas.queue_redraw()


func _on_boss_registered(boss: Node2D) -> void:
	if boss is EnemyBase:
		_boss = boss as EnemyBase
		_boss_hp_trail = _boss.health.get_ratio()
		_boss_portrait = _resolve_boss_portrait(boss)


func _on_boss_unregistered(boss: Node2D) -> void:
	if _boss == boss:
		_boss = null
		_boss_portrait = null


func _resolve_boss_portrait(boss: Node2D) -> Texture2D:
	if boss is VoidWeaverBoss:
		return PORTRAIT_MAP["VoidWeaverBoss"]
	elif boss is InquisitorVaelkBoss:
		return PORTRAIT_MAP["InquisitorVaelkBoss"]
	elif boss is FlamecallerRaggBoss:
		return PORTRAIT_MAP["FlamecallerRaggBoss"]
	elif boss is TwinArcanistsBoss:
		return PORTRAIT_MAP["TwinArcanistsBoss"]
	elif boss is ArchonSingularityBoss:
		return PORTRAIT_MAP["ArchonSingularityBoss"]
	elif boss is ArcaneSentinel:
		return PORTRAIT_MAP["ArcaneSentinel"]
	return null


func _draw_glass_panel(rect: Rect2, border_col: Color, border_w: float = 1.5, corners: bool = false, bg_alpha: float = 0.84) -> void:
	_canvas.draw_rect(Rect2(rect.position + Vector2(2.0, 3.0), rect.size), Color(0.01, 0.02, 0.05, 0.52))
	_canvas.draw_rect(rect, Color(0.04, 0.06, 0.115, bg_alpha))
	_canvas.draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 1.0, rect.size.x - 2.0, minf(15.0, rect.size.y * 0.36)), Color(1.0, 1.0, 1.0, 0.055))
	_canvas.draw_rect(rect, border_col, false, border_w)
	if corners and rect.size.x >= 28.0 and rect.size.y >= 20.0:
		_canvas.draw_rect(rect.grow(-3.0), Color(border_col.r, border_col.g, border_col.b, 0.24), false, 1.0)
	if corners:
		var c := border_col.lightened(0.28)
		var l := 7.0
		var p := rect.position
		var e := rect.end
		_canvas.draw_line(p, p + Vector2(l, 0.0), c, 2.0)
		_canvas.draw_line(p, p + Vector2(0.0, l), c, 2.0)
		_canvas.draw_line(Vector2(e.x, p.y), Vector2(e.x - l, p.y), c, 2.0)
		_canvas.draw_line(Vector2(e.x, p.y), Vector2(e.x, p.y + l), c, 2.0)
		_canvas.draw_line(Vector2(p.x, e.y), Vector2(p.x + l, e.y), c, 2.0)
		_canvas.draw_line(Vector2(p.x, e.y), Vector2(p.x, e.y - l), c, 2.0)
		_canvas.draw_line(e, e - Vector2(l, 0.0), c, 2.0)
		_canvas.draw_line(e, e - Vector2(0.0, l), c, 2.0)


func _on_canvas_draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return

	if _flash_timer > 0.0:
		var a := (_flash_timer / _flash_duration) * _flash_color.a
		_canvas.draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(_flash_color.r, _flash_color.g, _flash_color.b, a))

	_draw_player_panel(font)
	if _campaign_bar_active and (_boss == null or not is_instance_valid(_boss)):
		_draw_campaign_progress_bar(font)
	_draw_boss_panel(font)
	_draw_minimal_telemetry_and_dbm(font)
	_draw_cinematic_ribbon(font)
	_draw_transient_footer_hints(font)
	if help_overlay_open:
		_draw_help_overlay(font)
	_draw_center_banner(font)

	# Smooth scene transition curtain
	if _curtain_alpha > 0.005:
		_canvas.draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.02, 0.03, 0.07, _curtain_alpha))


func _draw_campaign_progress_bar(font: Font) -> void:
	var bar_box := Rect2(340.0, 16.0, 600.0, 52.0)
	_draw_glass_panel(bar_box, Color(0.86, 0.72, 0.40, 0.82), 1.6, true, 0.86)

	var header_left := "%s  ·  前往雾门" % _campaign_title
	_canvas.draw_string(font, bar_box.position + Vector2(14.0, 19.0), header_left, HORIZONTAL_ALIGNMENT_LEFT, 360.0, 12.2, Color(1.0, 0.90, 0.46))

	var mob_txt := ("残余守卫: %d" % _campaign_mobs) if _campaign_mobs > 0 else "区域肃清 ✓"
	var shrine_txt := "泉水已祝福 ✓" if _campaign_shrine_done else "前方有回血泉"
	var right_info := "%s   |   %s" % [mob_txt, shrine_txt]
	var right_col := Color(0.45, 0.96, 0.76) if _campaign_mobs == 0 else Color(0.82, 0.90, 1.0)
	_canvas.draw_string(font, bar_box.position + Vector2(14.0, 19.0), right_info, HORIZONTAL_ALIGNMENT_RIGHT, bar_box.size.x - 28.0, 10.6, right_col)

	# Progress track with Shrine (84%) & Boss Fog Gate (100%) diamond markers
	var track := Rect2(bar_box.position.x + 18.0, bar_box.position.y + 30.0, bar_box.size.x - 36.0, 10.0)
	_canvas.draw_rect(track, Color(0.06, 0.09, 0.16, 0.94))
	_canvas.draw_rect(track, Color(0.46, 0.62, 0.84, 0.55), false, 1.0)
	var fill_w := track.size.x * _campaign_progress
	if fill_w > 1.0:
		_canvas.draw_rect(Rect2(track.position, Vector2(fill_w, track.size.y)), Color(0.26, 0.88, 1.0, 0.92))
		_canvas.draw_rect(Rect2(track.position, Vector2(fill_w, 3.5)), Color(1.0, 1.0, 1.0, 0.30))

	# Shrine milestone marker (~84% along corridor)
	var sh_x := track.position.x + track.size.x * 0.84
	var sh_c := Color(0.32, 0.98, 0.72) if not _campaign_shrine_done else Color(0.56, 0.76, 0.86)
	var sh_mid := Vector2(sh_x, track.position.y + track.size.y * 0.5)
	_canvas.draw_colored_polygon(PackedVector2Array([
		sh_mid + Vector2(0.0, -7.0), sh_mid + Vector2(6.0, 0.0),
		sh_mid + Vector2(0.0, 7.0), sh_mid + Vector2(-6.0, 0.0),
	]), sh_c)

	# Boss Fog Gate end marker (100%)
	var bg_mid := Vector2(track.end.x, track.position.y + track.size.y * 0.5)
	_canvas.draw_colored_polygon(PackedVector2Array([
		bg_mid + Vector2(0.0, -8.5), bg_mid + Vector2(7.5, 0.0),
		bg_mid + Vector2(0.0, 8.5), bg_mid + Vector2(-7.5, 0.0),
	]), Color(1.0, 0.42, 0.38))

	# Player luminous cursor diamond
	var cur_x := track.position.x + fill_w
	var cur_mid := Vector2(cur_x, track.position.y + track.size.y * 0.5)
	_canvas.draw_circle(cur_mid, 6.5, Color(1.0, 0.92, 0.44, 0.35))
	_canvas.draw_circle(cur_mid, 4.0, Color(1.0, 0.94, 0.58))


func _draw_player_panel(font: Font) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	var base := Vector2(22.0, 18.0)
	var hp_rect := Rect2(base, Vector2(236.0, 20.0))
	var hp_ratio := _player.health.get_ratio()
	var low_hp := hp_ratio <= 0.32
	var hp_border := Color(1.0, 0.34, 0.42, 0.7 + 0.3 * sin(_ui_time * 10.0)) if low_hp else Color(0.86, 0.72, 0.40, 0.78)
	_draw_glass_panel(hp_rect.grow(2.5), hp_border, 1.6, true)

	var hp_col := Color(0.18, 0.88, 0.64) if hp_ratio > 0.35 else Color(0.96, 0.24, 0.36)
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * _player_hp_trail, hp_rect.size.y)), Color(1.0, 0.86, 0.42, 0.68))
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * hp_ratio, hp_rect.size.y)), hp_col)
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * hp_ratio, 6.0)), Color(1.0, 1.0, 1.0, 0.24))
	_canvas.draw_string(font, base + Vector2(9.0, 15.0), "HP  %d / %d" % [int(ceilf(_player.health.current_hp)), int(_player.health.max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11.8, Color.WHITE)

	# 3 Sculpted Skill Medallions (Charge / Kick / Shockwave) with Ready-Flash pulse
	var cds := _player.get_cooldown_state()
	var pad := CombatFeel.using_gamepad
	var k_charge := "B/RB" if pad else KeybindManager.get_action_key_label("charge")
	var k_kick := "Y/LB" if pad else (KeybindManager.get_action_key_label("interrupt") + "/右")
	var k_spell := "LT" if pad else KeybindManager.get_action_key_label("cast_spell")
	var skills := [
		{"name": "冲锋", "key": k_charge, "cd": cds["charge_cd"], "max": cds["charge_max"], "col": Color(0.24, 0.90, 1.0), "ready": cds["charge_cur"] > 0, "icon": "charge", "pips": [cds["charge_cur"], cds["charge_cap"]], "flash": 0.0},
		{"name": "打断踢", "key": k_kick, "cd": cds["kick_cd"], "max": cds["kick_max"], "col": Color(1.0, 0.86, 0.28), "ready": cds["kick_cd"] <= 0.0, "icon": "kick", "pips": [], "flash": _kick_ready_flash},
		{"name": "击晕波", "key": k_spell, "cd": cds["spell_cd"], "max": cds["spell_max"], "col": Color(0.76, 0.46, 1.0), "ready": cds["spell_cd"] <= 0.0, "icon": "stun", "pips": [], "flash": _spell_ready_flash},
	]

	for i in skills.size():
		var s: Dictionary = skills[i]
		var box := Rect2(base + Vector2(i * 81.0, 30.0), Vector2(74.0, 50.0))
		var cd_val: float = s["cd"]
		var cd_max: float = maxf(0.01, s["max"])
		var ready: bool = s["ready"]
		var col: Color = s["col"]
		var r_flash: float = s["flash"]

		_draw_glass_panel(box, col if ready else Color(0.28, 0.34, 0.46, 0.72), 2.0 if ready else 1.2, ready)
		if ready:
			_canvas.draw_rect(box, Color(col.r, col.g, col.b, 0.13 + r_flash * 0.35))
		else:
			var frac := clampf(cd_val / cd_max, 0.0, 1.0)
			_canvas.draw_rect(Rect2(box.position.x, box.position.y + box.size.y * (1.0 - frac), box.size.x, box.size.y * frac), Color(0.01, 0.02, 0.06, 0.68))
			_canvas.draw_line(Vector2(box.position.x, box.position.y + box.size.y * (1.0 - frac)), Vector2(box.end.x, box.position.y + box.size.y * (1.0 - frac)), Color(col.r, col.g, col.b, 0.65), 1.5)

		if r_flash > 0.01:
			_canvas.draw_rect(box.grow(r_flash * 4.0), Color(1.0, 1.0, 1.0, r_flash * 0.65), false, 2.0)

		var ic := box.position + Vector2(box.size.x - 13.0, 13.0)
		var ic_col := col if ready else Color(0.45, 0.50, 0.60)
		if s["icon"] == "charge":
			_canvas.draw_polyline(PackedVector2Array([ic + Vector2(-5.0, -4.0), ic + Vector2(2.0, 0.0), ic + Vector2(-5.0, 4.0)]), ic_col, 2.0)
			_canvas.draw_polyline(PackedVector2Array([ic + Vector2(0.0, -4.0), ic + Vector2(6.0, 0.0), ic + Vector2(0.0, 4.0)]), ic_col, 2.0)
		elif s["icon"] == "kick":
			_canvas.draw_arc(ic, 5.5, -1.0, 1.0, 10, ic_col, 2.2)
		else:
			_canvas.draw_circle(ic, 4.0, Color(ic_col.r, ic_col.g, ic_col.b, 0.55))
			_canvas.draw_arc(ic, 6.0, 0.0, TAU, 16, ic_col, 1.6)

		_canvas.draw_string(font, box.position + Vector2(6.0, 17.0), s["name"], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 18.0, 10.8, Color.WHITE if ready else Color(0.60, 0.65, 0.74))

		var pips: Array = s["pips"]
		if pips.size() == 2:
			var cur_c: int = pips[0]
			var cap_c: int = pips[1]
			for p_idx in range(cap_c):
				var px := box.position.x + 12.0 + float(p_idx) * 14.0
				var py := box.position.y + 27.0
				var pcol := col if p_idx < cur_c else Color(0.22, 0.28, 0.40)
				_canvas.draw_colored_polygon(PackedVector2Array([Vector2(px, py - 3.5), Vector2(px + 3.5, py), Vector2(px, py + 3.5), Vector2(px - 3.5, py)]), pcol)

		var sub_txt: String = (s["key"] if cd_val <= 0.0 else "%.1fs" % cd_val)
		var sub_col := col if ready else Color(1.0, 0.74, 0.36)
		_canvas.draw_string(font, box.position + Vector2(0.0, 42.5), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 10.2, sub_col)

	# Sleek Overcharged Rail-Shot micro-gauge (fills over 7 shots or lights golden when primed!)
	var oc_rect := Rect2(base + Vector2(0.0, 84.0), Vector2(236.0, 16.0))
	var oc_ready := _player.overcharge_ready
	var oc_col := Color(1.0, 0.88, 0.30) if oc_ready else Color(0.28, 0.86, 1.0)
	_canvas.draw_rect(oc_rect, Color(0.04, 0.06, 0.12, 0.88))
	var oc_frac := 1.0 if oc_ready else (float(_player._shot_combo_count) / 7.0)
	_canvas.draw_rect(Rect2(oc_rect.position, Vector2(oc_rect.size.x * oc_frac, oc_rect.size.y)), Color(oc_col.r, oc_col.g, oc_col.b, 0.94 if oc_ready else 0.56))
	if oc_ready:
		_canvas.draw_rect(Rect2(oc_rect.position, Vector2(oc_rect.size.x, 4.0)), Color(1.0, 1.0, 1.0, 0.34))
	_canvas.draw_rect(oc_rect, Color(oc_col.r, oc_col.g, oc_col.b, 0.92 if oc_ready else 0.48), false, 1.3)
	var oc_txt := "★ 穿透蓄力重炮就绪 [J/左键]" if oc_ready else "蓄力重炮  %d / 7" % _player._shot_combo_count
	_canvas.draw_string(font, oc_rect.position + Vector2(6.0, 12.2), oc_txt, HORIZONTAL_ALIGNMENT_LEFT, 224.0, 10.0, Color(0.04, 0.05, 0.10) if oc_ready else Color(0.80, 0.90, 1.0))

	# Sleek compact Loadout micro-tag (Talent + Relics)
	var talent := CombatStats.get_talent_profile()
	var t_col: Color = talent["color"]
	var relics := CombatStats.get_equipped_relic_data()
	var r_names := PackedStringArray()
	for r: RelicData in relics:
		r_names.append(r.short_name)
	var loadout_txt := "%s" % talent["short"] + ((" · " + "+".join(r_names)) if not r_names.is_empty() else "")
	var l_rect := Rect2(base + Vector2(0.0, 105.0), Vector2(236.0, 19.0))
	_draw_glass_panel(l_rect, Color(t_col.r, t_col.g, t_col.b, 0.50), 1.0, false, 0.72)
	_canvas.draw_string(font, l_rect.position + Vector2(7.0, 13.5), loadout_txt, HORIZONTAL_ALIGNMENT_LEFT, 222.0, 9.5, Color(0.84, 0.90, 0.98))

	var next_y := 129.0
	var buff_rem: float = cds["buff_rem"]
	if buff_rem > 0.0:
		var b_rect := Rect2(base + Vector2(0.0, next_y), Vector2(236.0, 18.0))
		var bonus_pct := int(roundf((cds["buff_mult"] - 1.0) * 100.0))
		_canvas.draw_rect(b_rect, Color(0.10, 0.08, 0.03, 0.92))
		_canvas.draw_rect(Rect2(b_rect.position, Vector2(b_rect.size.x * (buff_rem / cds["buff_max"]), b_rect.size.y)), Color(1.0, 0.84, 0.24))
		_canvas.draw_rect(b_rect, Color(1.0, 0.96, 0.58), false, 1.5)
		_canvas.draw_string(font, b_rect.position + Vector2(7.0, 13.5), "★ 断法增伤 +%d%%  %.1fs" % [bonus_pct, buff_rem], HORIZONTAL_ALIGNMENT_LEFT, -1, 10.8, Color(0.06, 0.06, 0.08))
		next_y += 23.0

	if CombatFeel.interrupt_streak >= 2:
		var st_rect := Rect2(base + Vector2(0.0, next_y), Vector2(138.0, 20.0))
		_draw_glass_panel(st_rect, Color(1.0, 0.90, 0.32), 1.5, true)
		_canvas.draw_string(font, st_rect.position + Vector2(8.0, 14.5), "★ 连断 x%d!" % CombatFeel.interrupt_streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 11.2, Color(1.0, 0.92, 0.38))


func _draw_boss_panel(font: Font) -> void:
	if _boss == null or not is_instance_valid(_boss) or _boss.health.is_dead:
		return

	var bar_w := 490.0
	var start_x := (1280.0 - bar_w) * 0.5 + 18.0
	var hp_rect := Rect2(start_x, 30.0, bar_w, 20.0)

	if _boss_portrait != null:
		var med_rect := Rect2(start_x - 54.0, 16.0, 46.0, 46.0)
		_draw_glass_panel(med_rect.grow(2.0), Color(0.95, 0.78, 0.40, 0.92), 1.8, true)
		_canvas.draw_texture_rect(_boss_portrait, med_rect, false)

	_canvas.draw_string(font, Vector2(start_x + 1.5, 24.0), _boss.display_name, HORIZONTAL_ALIGNMENT_LEFT, bar_w, 15.5, Color(0.02, 0.03, 0.06, 0.92))
	_canvas.draw_string(font, Vector2(start_x, 22.5), _boss.display_name, HORIZONTAL_ALIGNMENT_LEFT, bar_w, 15.5, Color(1.0, 0.94, 0.80))
	var hp_pct := int(roundf(_boss.health.get_ratio() * 100.0))
	_canvas.draw_string(font, Vector2(start_x, 22.5), "%d%%" % hp_pct, HORIZONTAL_ALIGNMENT_RIGHT, bar_w, 12.5, Color(0.95, 0.84, 0.66))

	_draw_glass_panel(hp_rect.grow(3.0), Color(0.92, 0.76, 0.42, 0.88), 1.8, true)
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * _boss_hp_trail, hp_rect.size.y)), Color(1.0, 0.72, 0.36, 0.76))
	var fill_w := hp_rect.size.x * _boss.health.get_ratio()
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(fill_w, hp_rect.size.y)), Color(0.84, 0.14, 0.32))
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(fill_w, 6.0)), Color(1.0, 0.58, 0.68, 0.36))

	var notches: Array[float] = [0.50]
	if _boss is InquisitorVaelkBoss or _boss is ArchonSingularityBoss:
		notches = [0.65, 0.30]
	for frac: float in notches:
		var mx: float = start_x + bar_w * frac
		_canvas.draw_line(Vector2(mx, hp_rect.position.y), Vector2(mx, hp_rect.end.y), Color(1.0, 0.92, 0.52, 0.92), 2.0)
		var dia := PackedVector2Array([
			Vector2(mx, hp_rect.position.y - 4.0), Vector2(mx + 4.0, hp_rect.position.y),
			Vector2(mx, hp_rect.position.y + 4.0), Vector2(mx - 4.0, hp_rect.position.y),
		])
		_canvas.draw_colored_polygon(dia, Color(1.0, 0.92, 0.55))

	var st_rect := Rect2(start_x + 12.0, 56.0, bar_w - 24.0, 8.0)
	_canvas.draw_rect(st_rect.grow(1.5), Color(0.03, 0.05, 0.10, 0.92))
	if _boss.stagger.is_staggered:
		var pulse := 0.75 + 0.25 * sin(_ui_time * 14.0)
		_canvas.draw_rect(st_rect, Color(1.0, 0.86, 0.26, pulse))
		_canvas.draw_string(font, Vector2(start_x, 78.0), "★ 破防眩晕 — 承受 1.5x 易伤! ★", HORIZONTAL_ALIGNMENT_CENTER, bar_w, 12.5, Color(1.0, 0.92, 0.36))
	else:
		_canvas.draw_rect(Rect2(st_rect.position, Vector2(st_rect.size.x * _boss.stagger.get_ratio(), st_rect.size.y)), Color(0.88, 0.94, 1.0))
		_canvas.draw_rect(st_rect, Color(0.62, 0.72, 0.88, 0.82), false, 1.0)

	_draw_boss_master_cast_bar(font, start_x + 30.0, 80.0, bar_w - 60.0)


func _draw_boss_master_cast_bar(font: Font, x: float, y: float, w: float) -> void:
	if _boss == null or _boss.cast_bar == null:
		return
	var cb := _boss.cast_bar
	if not cb.is_casting or cb.current_spell == null:
		return

	var sp := cb.current_spell
	var rect := Rect2(x, y, w, 23.0)
	var progress := cb.get_progress()
	var rem := cb.get_remaining_time()
	var in_last_sec := cb.is_in_last_second_window()

	var cb_mode := SaveManager.is_colorblind_palette()
	var base_col := sp.get_display_color(cb_mode)
	var fill_col := base_col
	var badge_bg := base_col if cb_mode else Color(0.98, 0.78, 0.18)
	var badge_txt := "!"
	if sp.requires_stun_to_interrupt:
		fill_col = Color(1.0, 0.92, 0.72) if in_last_sec else (base_col if cb_mode else Color(0.76, 0.36, 1.0))
		badge_bg = base_col if cb_mode else Color(0.76, 0.36, 1.0)
		badge_txt = "晕"
	elif sp.interruptible:
		fill_col = Color(1.0, 0.96, 0.52) if in_last_sec else (base_col if cb_mode else Color(0.22, 0.88, 1.0))
		badge_bg = base_col if cb_mode else Color(0.98, 0.82, 0.22)
		badge_txt = "踢"
	else:
		fill_col = base_col if cb_mode else Color(0.96, 0.24, 0.36)
		badge_bg = base_col if cb_mode else Color(0.88, 0.18, 0.30)
		badge_txt = "躲"

	_draw_glass_panel(rect.grow(2.5), fill_col.lightened(0.28), 2.2 if in_last_sec else 1.8, true)
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * progress, rect.size.y)), fill_col)
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * progress, 7.0)), Color(1.0, 1.0, 1.0, 0.28))

	if (sp.interruptible or sp.requires_stun_to_interrupt) and sp.cast_time > sp.last_second_window:
		var marker_frac := clampf(sp.last_second_window / maxf(0.05, sp.cast_time), 0.0, 1.0)
		var marker_ratio := marker_frac if sp.is_channel else (1.0 - marker_frac)
		var mx := rect.position.x + rect.size.x * marker_ratio
		if not sp.is_channel:
			var sweet_w := rect.end.x - mx
			var glow_a := 0.24 + 0.16 * sin(_ui_time * 14.0)
			_canvas.draw_rect(Rect2(mx, rect.position.y, sweet_w, rect.size.y), Color(1.0, 0.92, 0.36, glow_a))
		_canvas.draw_line(Vector2(mx, rect.position.y), Vector2(mx, rect.end.y), Color.WHITE, 2.4)

	var b_rect := Rect2(rect.position.x - 30.0, rect.position.y - 1.0, 26.0, rect.size.y + 2.0)
	_canvas.draw_rect(b_rect, badge_bg)
	_canvas.draw_rect(b_rect, Color(1.0, 1.0, 1.0, 0.55), false, 1.0)
	_canvas.draw_string(font, b_rect.position + Vector2(0.0, 17.0), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, b_rect.size.x, 12.5, Color(0.05, 0.07, 0.12))

	_canvas.draw_string(font, rect.position + Vector2(9.0, 16.5), sp.display_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 62.0, 12.2, Color(0.05, 0.07, 0.12) if progress > 0.38 else Color.WHITE)
	_canvas.draw_string(font, rect.position + Vector2(0.0, 16.5), "%.1fs  " % rem, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x, 12.2, Color.WHITE)


func _draw_minimal_telemetry_and_dbm(font: Font) -> void:
	# Sleek whisper-quiet commercial Action-RPG top-right status strip
	var diff := CombatStats.get_difficulty_profile()
	var stats := CombatStats.get_summary()
	var pill := Rect2(972.0, 18.0, 286.0, 34.0)
	_draw_glass_panel(pill, Color((diff["color"] as Color).r, (diff["color"] as Color).g, (diff["color"] as Color).b, 0.72), 1.4, true, 0.78)

	var total_sec := int(stats["elapsed_time"])
	var mm := total_sec / 60
	var ss := total_sec % 60
	var time_str := "%02d:%02d" % [mm, ss]
	_canvas.draw_string(font, pill.position + Vector2(10.0, 21.5), "[%s]" % diff["name"], HORIZONTAL_ALIGNMENT_LEFT, 58.0, 11.5, diff["color"])
	_canvas.draw_string(font, pill.position + Vector2(64.0, 21.5), "%s  ·  DPS %.0f" % [time_str, stats["dps"]], HORIZONTAL_ALIGNMENT_LEFT, 152.0, 11.5, Color(0.84, 0.92, 1.0))
	_canvas.draw_string(font, pill.position + Vector2(204.0, 21.5), "[H] 键位", HORIZONTAL_ALIGNMENT_RIGHT, 72.0, 10.2, Color(0.62, 0.76, 0.94))

	var dbm_y := 58.0
	if CombatStats.practice_phase_jump_used:
		var pr_panel := Rect2(972.0, dbm_y, 286.0, 22.0)
		_draw_glass_panel(pr_panel, Color(1.0, 0.82, 0.28, 0.90), 1.3, false, 0.86)
		_canvas.draw_string(font, pr_panel.position + Vector2(9.0, 15.0), "★ 阶段练习模式（按 P 跳阶段 · 不计纪录）", HORIZONTAL_ALIGNMENT_LEFT, 268.0, 10.0, Color(1.0, 0.92, 0.46))
		dbm_y += 26.0
	if not CombatStats.active_affixes.is_empty():
		var af_panel := Rect2(972.0, dbm_y, 286.0, 22.0)
		_draw_glass_panel(af_panel, Color(1.0, 0.56, 0.22, 0.85), 1.2, false, 0.82)
		_canvas.draw_string(font, af_panel.position + Vector2(9.0, 15.0), "词缀: %s" % AffixConfig.format_affix_names(CombatStats.active_affixes), HORIZONTAL_ALIGNMENT_LEFT, 268.0, 10.2, Color(1.0, 0.80, 0.38))
		dbm_y += 26.0

	# WoW DBM Live Raid Mechanics Tracker (auto-detects active Towers, Tethers, Explosive Orbs & Add Casters!)
	var alerts: Array[Dictionary] = []
	var tree := get_tree()
	if tree != null:
		for t_node in tree.get_nodes_in_group("soak_towers"):
			if is_instance_valid(t_node) and t_node is SoakTower:
				var tw := t_node as SoakTower
				var rem := maxf(0.0, tw.duration - tw.elapsed)
				alerts.append({"txt": "◆ 踩圈符文塔  %.1fs" % rem, "frac": clampf(rem / maxf(0.1, tw.duration), 0.0, 1.0), "col": Color(1.0, 0.80, 0.24), "pos": tw.global_position})
		for l_node in tree.get_nodes_in_group("tether_links"):
			if is_instance_valid(l_node) and l_node is TetherLink:
				var tl := l_node as TetherLink
				var rem := maxf(0.0, tl.duration - tl.elapsed)
				alerts.append({"txt": "◆ 拉断能量连线  %.1fs" % rem, "frac": clampf(rem / maxf(0.1, tl.duration), 0.0, 1.0), "col": Color(1.0, 0.46, 0.18), "pos": Vector2.ZERO})
		for e_node in tree.get_nodes_in_group("enemies"):
			if is_instance_valid(e_node) and e_node is EnemyBase:
				var eb := e_node as EnemyBase
				if not eb.is_main_boss and not eb.health.is_dead and eb.cast_bar != null and eb.cast_bar.is_casting and eb.cast_bar.current_spell != null:
					var sp := eb.cast_bar.current_spell
					if sp.interruptible or sp.requires_stun_to_interrupt:
						var is_orb := eb is ExplosiveOrb
						var tag := "快踢/点爆!" if is_orb else ("紫条击晕" if sp.requires_stun_to_interrupt else "青金踢断")
						var c := Color(1.0, 0.74, 0.20) if is_orb else (Color(0.78, 0.42, 1.0) if sp.requires_stun_to_interrupt else Color(0.28, 0.92, 1.0))
						var rem := eb.cast_bar.get_remaining_time()
						var short_name := _short_enemy_name(eb.display_name)
						alerts.append({"txt": "◆ %s (%s) %.1fs" % [short_name, tag, rem], "frac": clampf(1.0 - eb.cast_bar.get_progress(), 0.0, 1.0), "col": c, "pos": eb.global_position})

	var xform := get_viewport().get_canvas_transform() if get_viewport() != null else Transform2D.IDENTITY
	for idx in range(mini(alerts.size(), 3)):
		var al: Dictionary = alerts[idx]
		var col: Color = al["col"]
		var rect := Rect2(972.0, dbm_y, 286.0, 22.0)
		_draw_glass_panel(rect, Color(col.r, col.g, col.b, 0.85), 1.2, false, 0.84)
		_canvas.draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 1.0, (rect.size.x - 2.0) * float(al["frac"]), rect.size.y - 2.0), Color(col.r, col.g, col.b, 0.22))
		_canvas.draw_string(font, rect.position + Vector2(9.0, 15.0), str(al["txt"]), HORIZONTAL_ALIGNMENT_LEFT, 268.0, 10.5, col.lightened(0.18))
		dbm_y += 26.0

		# Peripheral directional pointer in SCREEN coordinates (works in both Arenas & 3200px Campaign!)
		var target_world: Vector2 = al["pos"]
		if target_world != Vector2.ZERO and _player != null and is_instance_valid(_player):
			var player_scr: Vector2 = xform * _player.global_position
			var target_scr: Vector2 = xform * target_world
			var delta_v := target_scr - player_scr
			if delta_v.length() > 190.0:
				var d := delta_v.normalized()
				var tip := player_scr + d * 68.0
				tip.x = clampf(tip.x, 42.0, 1238.0)
				tip.y = clampf(tip.y, 118.0, 654.0)
				var perp := Vector2(-d.y, d.x)
				var pulse_a := 0.58 + 0.42 * sin(_ui_time * 12.0)
				_canvas.draw_colored_polygon(PackedVector2Array([tip + d * 11.0, tip - d * 6.0 + perp * 6.5, tip - d * 6.0 - perp * 6.5]), Color(col.r, col.g, col.b, pulse_a))


func _short_enemy_name(raw: String) -> String:
	var s := raw.strip_edges()
	var p_idx := s.find("(")
	if p_idx > 0:
		s = s.left(p_idx).strip_edges()
	var cp_idx := s.find("（")
	if cp_idx > 0:
		s = s.left(cp_idx).strip_edges()
	if s.begins_with("精英 · "):
		s = s.substr(5).strip_edges()
	elif s.begins_with("精英·"):
		s = s.substr(3).strip_edges()
	if s.length() > 7:
		s = s.left(7)
	return s


func _draw_cinematic_ribbon(font: Font) -> void:
	if _ribbon_timer <= 0.0 or _ribbon_title.is_empty():
		return
	var elapsed := _ribbon_duration - _ribbon_timer
	var alpha := 1.0
	if elapsed < 0.25:
		alpha = elapsed / 0.25
	elif _ribbon_timer < 0.42:
		alpha = _ribbon_timer / 0.42
	alpha = clampf(alpha, 0.0, 1.0)
	var slide := (1.0 - minf(1.0, elapsed / 0.25)) * 22.0

	var ry := 142.0 + slide
	var band := Rect2(340.0, ry, 600.0, 62.0)
	_canvas.draw_rect(band, Color(0.022, 0.032, 0.072, 0.76 * alpha))
	_canvas.draw_line(Vector2(320.0, ry), Vector2(960.0, ry), Color(_ribbon_col.r, _ribbon_col.g, _ribbon_col.b, 0.88 * alpha), 1.8)
	_canvas.draw_line(Vector2(360.0, ry + 62.0), Vector2(920.0, ry + 62.0), Color(1.0, 0.88, 0.42, 0.72 * alpha), 1.3)
	for dx_tip: float in [320.0, 960.0]:
		var dp := Vector2(dx_tip, ry)
		_canvas.draw_colored_polygon(PackedVector2Array([dp + Vector2(0.0, -4.0), dp + Vector2(4.0, 0.0), dp + Vector2(0.0, 4.0), dp + Vector2(-4.0, 0.0)]), Color(_ribbon_col.r, _ribbon_col.g, _ribbon_col.b, 0.92 * alpha))
	_canvas.draw_string(font, Vector2(340.0, ry + 30.0), _ribbon_title, HORIZONTAL_ALIGNMENT_CENTER, 600.0, 22.0, Color(1.0, 0.94, 0.78, alpha))
	_canvas.draw_string(font, Vector2(340.0, ry + 51.0), _ribbon_sub, HORIZONTAL_ALIGNMENT_CENTER, 600.0, 11.4, Color(_ribbon_col.r, _ribbon_col.g, _ribbon_col.b, 0.96 * alpha))


func _draw_transient_footer_hints(font: Font) -> void:
	if not CombatFeel.web_audio_unlocked:
		var apill := Rect2(440.0, 672.0, 400.0, 26.0)
		_draw_glass_panel(apill, Color(1.0, 0.86, 0.30, 0.9), 1.4, true)
		_canvas.draw_string(font, apill.position + Vector2(0.0, 17.5), "点击画面或按任意键激活网页音效与输入", HORIZONTAL_ALIGNMENT_CENTER, apill.size.x, 11.5, Color(1.0, 0.92, 0.48))
		return

	if _mode_label.contains("训练房") and not help_overlay_open and _banner_title.is_empty():
		var tpill := Rect2(360.0, 678.0, 560.0, 24.0)
		_canvas.draw_rect(tpill, Color(0.03, 0.05, 0.10, 0.72))
		_canvas.draw_rect(tpill, Color(0.32, 0.88, 1.0, 0.48), false, 1.0)
		_canvas.draw_string(font, tpill.position + Vector2(0.0, 16.0), "训练房  ·  [B] 切流派  ·  [Tab] 切难度  ·  [H] 机制速查  ·  [Esc] 暂停", HORIZONTAL_ALIGNMENT_CENTER, tpill.size.x, 10.5, Color(0.84, 0.94, 1.0, 0.92))
		return

	if _intro_hint_timer > 0.0 and not help_overlay_open and _banner_title.is_empty():
		var a := clampf(_intro_hint_timer / 1.2, 0.0, 1.0)
		var hpill := Rect2(430.0, 678.0, 420.0, 24.0)
		_canvas.draw_rect(hpill, Color(0.03, 0.05, 0.10, 0.65 * a))
		_canvas.draw_rect(hpill, Color(0.36, 0.76, 0.96, 0.45 * a), false, 1.0)
		_canvas.draw_string(font, hpill.position + Vector2(0.0, 16.0), "按 [H] 随时查看键位与三色打断机制  ·  [Esc] 暂停设置", HORIZONTAL_ALIGNMENT_CENTER, hpill.size.x, 10.5, Color(0.84, 0.92, 1.0, a))


func _draw_help_overlay(font: Font) -> void:
	var box := Rect2(300.0, 162.0, 680.0, 350.0)
	_draw_glass_panel(box, Color(0.36, 0.86, 1.0, 0.92), 2.0, true, 0.95)
	_canvas.draw_string(font, box.position + Vector2(0.0, 34.0), "战斗操作与三色打断速查  //  [H] 关闭", HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 17.0, Color(1.0, 0.90, 0.38))
	_canvas.draw_line(box.position + Vector2(28.0, 48.0), box.position + Vector2(box.size.x - 28.0, 48.0), Color(1.0, 0.84, 0.36, 0.45), 1.2)

	var ml := KeybindManager.get_action_key_label("move_left")
	var mr := KeybindManager.get_action_key_label("move_right")
	var jmp := KeybindManager.get_action_key_label("jump")
	var sht := KeybindManager.get_action_key_label("shoot")
	var chg := KeybindManager.get_action_key_label("charge")
	var kik := KeybindManager.get_action_key_label("interrupt")
	var spl := KeybindManager.get_action_key_label("cast_spell")

	var rows := [
		["移动 / 跳跃 / 快落", "%s / %s  ·  %s 二段跳  ·  空中按 S 快落" % [ml, mr, jmp], Color(0.84, 0.92, 1.0)],
		["射击 & 蓄力穿透重炮", "%s / 左键 连射 7 发、打断或极限闪避自动装填穿透重炮!" % sht, Color(1.0, 0.90, 0.38)],
		["冲锋 & 极限闪避", "%s 无敌帧穿过红条/弹幕触发极限闪避（慢放+回充能）" % chg, Color(0.36, 0.94, 1.0)],
		["◆ 青金条 → 打断踢", "%s / 右键 突刺踢断（空中可滞空反冲 · 压哨享+35%%伤）" % kik, Color(1.0, 0.88, 0.34)],
		["◆ 紫色条 → 击晕打断", "%s 蓄力奥术震荡波（强控硬晕 / 重削韧破防）" % spl, Color(0.82, 0.52, 1.0)],
		["◆ 红色条 → 不可打断", "用冲锋极限闪避或跳跃高台规避主动预警" , Color(1.0, 0.36, 0.46)],
		["快捷功能", "P 跳阶段练习 · Tab 难度 · B 流派 · V 词缀 · F 瞄准 · R 重开", Color(0.68, 0.78, 0.92)],
	]
	for i in range(rows.size()):
		var ry := box.position.y + 78.0 + float(i) * 36.0
		_canvas.draw_string(font, Vector2(box.position.x + 32.0, ry), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, 195.0, 12.0, rows[i][2])
		_canvas.draw_string(font, Vector2(box.position.x + 232.0, ry), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, 420.0, 11.6, Color(0.90, 0.94, 1.0))


func _draw_center_banner(font: Font) -> void:
	if _banner_title.is_empty():
		return
	var is_death := _banner_title.contains("阵亡")
	var recap_lines: Array[String] = CombatStats.get_death_recap(4) if is_death else CombatStats.get_combat_highlights()
	var box_h := 228.0 + float(recap_lines.size()) * 21.0
	var box := Rect2(260.0, 152.0, 760.0, box_h)
	var border_col := Color(1.0, 0.34, 0.44) if is_death else Color(0.35, 0.90, 1.0)
	_canvas.draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.012, 0.018, 0.045, 0.58))
	_draw_glass_panel(box, border_col, 2.5, true, 0.96)
	_canvas.draw_string(font, box.position + Vector2(0.0, 42.0), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25, Color(1.0, 0.44, 0.48) if is_death else Color(1.0, 0.90, 0.38))
	_canvas.draw_string(font, box.position + Vector2(0.0, 72.0), _banner_sub, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 12.5, Color(0.86, 0.92, 0.98))

	var stats := CombatStats.get_summary()
	var grade_str := str(stats["grade"])
	var summary_line := "[%s|%s] %.1fs | DPS %.1f | 打断%.0f%%(压哨%d 闪避%d) | 机制:%d | 受击%d" % [
		stats["difficulty_name"],
		stats["talent_name"],
		stats["elapsed_time"],
		stats["dps"],
		stats["interrupt_rate"] * 100.0,
		stats["last_second_interrupts"],
		stats["perfect_dashes"],
		stats["soaks_completed"] + stats["pillar_crashes"] + stats["tethers_broken"],
		stats["times_damaged"],
	]
	_canvas.draw_string(font, box.position + Vector2(0.0, 106.0), summary_line, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 11.2, Color(0.45, 0.94, 1.0))

	# Animated S/A/B/C Ornate Grade Seal top-right on victory!
	if not is_death and _banner_age >= 0.14:
		var st_t := clampf((_banner_age - 0.14) / 0.16, 0.0, 1.0)
		var slam_scale := lerpf(1.9, 1.0, 1.0 - pow(1.0 - st_t, 3.0))
		var g_col := Color(1.0, 0.88, 0.28) if grade_str == "S" else (Color(0.32, 0.94, 1.0) if grade_str == "A" else Color(0.42, 0.94, 0.64))
		var sz := 66.0 * slam_scale
		var med := Rect2(box.end.x - 92.0 - (sz - 66.0) * 0.5, box.position.y + 16.0 - (sz - 66.0) * 0.5, sz, sz)
		_draw_glass_panel(med, g_col, 2.5, true, 0.96)
		_canvas.draw_rect(med.grow(-4.0), Color(g_col.r, g_col.g, g_col.b, 0.45), false, 1.0)
		_canvas.draw_string(font, med.position + Vector2(0.0, 14.0 * slam_scale), "RANK", HORIZONTAL_ALIGNMENT_CENTER, sz, int(roundf(8.5 * slam_scale)), Color(g_col.r, g_col.g, g_col.b, 0.85))
		_canvas.draw_string(font, med.position + Vector2(0.0, sz * 0.78), grade_str, HORIZONTAL_ALIGNMENT_CENTER, sz, int(roundf(31.0 * slam_scale)), g_col)

	var log_rect := Rect2(box.position.x + 28.0, box.position.y + 124.0, box.size.x - 56.0, box_h - 196.0)
	_draw_glass_panel(log_rect, Color(border_col.r, border_col.g, border_col.b, 0.60), 1.2)
	var header_txt := "死因复盘 // DEATH RECAP（最近关键承伤与漏断）" if is_death else "团本战斗复盘 // COMBAT LOG"
	_canvas.draw_string(font, log_rect.position + Vector2(12.0, 18.0), header_txt, HORIZONTAL_ALIGNMENT_LEFT, log_rect.size.x - 24.0, 11.5, Color(1.0, 0.86, 0.36))
	for i in range(recap_lines.size()):
		var l_col := Color(1.0, 0.68, 0.72) if is_death else Color(0.84, 0.92, 1.0)
		_canvas.draw_string(font, log_rect.position + Vector2(12.0, 40.0 + float(i) * 20.0), recap_lines[i], HORIZONTAL_ALIGNMENT_LEFT, log_rect.size.x - 24.0, 11.2, l_col)

	# Crisp clickable Action Buttons at bottom of Results Modal
	var mpos := _canvas.get_local_mouse_position()
	var btn_y := box.end.y - 54.0
	if _banner_can_next_act and not is_death:
		_banner_next_rect = Rect2(box.position.x + 36.0, btn_y, 224.0, 38.0)
		_banner_retry_rect = Rect2(box.position.x + 276.0, btn_y, 208.0, 38.0)
		_banner_lobby_rect = Rect2(box.position.x + 500.0, btn_y, 224.0, 38.0)
		var n_hov := _banner_next_rect.has_point(mpos)
		var r_hov := _banner_retry_rect.has_point(mpos)
		var l_hov := _banner_lobby_rect.has_point(mpos)
		_draw_glass_panel(_banner_next_rect, Color(1.0, 0.86, 0.32), 2.2 if n_hov else 1.6, true, 0.96 if n_hov else 0.88)
		_canvas.draw_string(font, _banner_next_rect.position + Vector2(0.0, 24.0), "◆ 进入下一章  [N]", HORIZONTAL_ALIGNMENT_CENTER, _banner_next_rect.size.x, 13.0, Color(1.0, 0.94, 0.56))
		_draw_glass_panel(_banner_retry_rect, Color(0.32, 0.94, 1.0), 2.0 if r_hov else 1.4, true, 0.94 if r_hov else 0.84)
		_canvas.draw_string(font, _banner_retry_rect.position + Vector2(0.0, 24.0), "再战本章  [R]", HORIZONTAL_ALIGNMENT_CENTER, _banner_retry_rect.size.x, 12.6, Color.WHITE)
		_draw_glass_panel(_banner_lobby_rect, Color(0.72, 0.80, 0.94), 2.0 if l_hov else 1.4, true, 0.92 if l_hov else 0.82)
		_canvas.draw_string(font, _banner_lobby_rect.position + Vector2(0.0, 24.0), "返回圣殿地图  [Esc]", HORIZONTAL_ALIGNMENT_CENTER, _banner_lobby_rect.size.x, 12.6, Color(0.88, 0.93, 1.0))
	else:
		_banner_next_rect = Rect2()
		_banner_retry_rect = Rect2(box.position.x + 120.0, btn_y, 240.0, 38.0)
		_banner_lobby_rect = Rect2(box.end.x - 360.0, btn_y, 240.0, 38.0)
		var r_hov := _banner_retry_rect.has_point(mpos)
		var l_hov := _banner_lobby_rect.has_point(mpos)
		_draw_glass_panel(_banner_retry_rect, Color(0.32, 0.94, 1.0), 2.0 if r_hov else 1.4, true, 0.94 if r_hov else 0.84)
		_canvas.draw_string(font, _banner_retry_rect.position + Vector2(0.0, 24.0), "◆ 再战一次  [R]", HORIZONTAL_ALIGNMENT_CENTER, _banner_retry_rect.size.x, 13.0, Color.WHITE)
		_draw_glass_panel(_banner_lobby_rect, Color(1.0, 0.86, 0.36), 2.0 if l_hov else 1.4, true, 0.94 if l_hov else 0.84)
		_canvas.draw_string(font, _banner_lobby_rect.position + Vector2(0.0, 24.0), "返回圣殿大厅  [Esc]", HORIZONTAL_ALIGNMENT_CENTER, _banner_lobby_rect.size.x, 13.0, Color(1.0, 0.92, 0.52))
