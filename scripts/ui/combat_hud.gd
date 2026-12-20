class_name CombatHUD
extends CanvasLayer

var _player: PlayerController = null
var _boss: EnemyBase = null
var _mode_label: String = "连战试炼 (精英 -> 终极Boss)"
var _banner_title: String = ""
var _banner_sub: String = ""
var _canvas: Control = null

var _player_hp_trail: float = 1.0
var _boss_hp_trail: float = 1.0
var _ui_time: float = 0.0
var _flash_color: Color = Color.TRANSPARENT
var _flash_timer: float = 0.0
var _flash_duration: float = 0.2


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)

	GameEvents.boss_registered.connect(_on_boss_registered)
	GameEvents.boss_unregistered.connect(_on_boss_unregistered)
	GameEvents.screen_flash_requested.connect(_on_screen_flash_requested)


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


func show_banner(title: String, subtitle: String) -> void:
	_banner_title = title
	_banner_sub = subtitle


func clear_banner() -> void:
	_banner_title = ""
	_banner_sub = ""


func _process(delta: float) -> void:
	_ui_time += delta
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _player != null and is_instance_valid(_player):
		var pr := _player.health.get_ratio()
		_player_hp_trail = move_toward(_player_hp_trail, pr, delta * 0.45) if pr < _player_hp_trail else pr
	if _boss != null and is_instance_valid(_boss):
		var br := _boss.health.get_ratio()
		_boss_hp_trail = move_toward(_boss_hp_trail, br, delta * 0.35) if br < _boss_hp_trail else br
	if _canvas != null:
		_canvas.queue_redraw()


func _on_boss_registered(boss: Node2D) -> void:
	if boss is EnemyBase:
		_boss = boss as EnemyBase
		_boss_hp_trail = _boss.health.get_ratio()


func _on_boss_unregistered(boss: Node2D) -> void:
	if _boss == boss:
		_boss = null


func _draw_glass_panel(rect: Rect2, border_col: Color, border_w: float = 1.5, corners: bool = false) -> void:
	_canvas.draw_rect(Rect2(rect.position + Vector2(2.0, 3.0), rect.size), Color(0.01, 0.02, 0.05, 0.55))
	_canvas.draw_rect(rect, Color(0.045, 0.065, 0.125, 0.86))
	_canvas.draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 1.0, rect.size.x - 2.0, minf(16.0, rect.size.y * 0.36)), Color(1.0, 1.0, 1.0, 0.05))
	_canvas.draw_rect(rect, border_col, false, border_w)
	if corners:
		var c := border_col.lightened(0.25)
		var l := 7.0
		var p := rect.position
		var e := rect.end
		_canvas.draw_line(p, p + Vector2(l, 0.0), c, 2.0)
		_canvas.draw_line(p, p + Vector2(0.0, l), c, 2.0)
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
	_draw_boss_panel(font)
	_draw_mode_panel(font)
	_draw_controls_footer(font)
	_draw_web_audio_hint(font)
	_draw_center_banner(font)


func _draw_player_panel(font: Font) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	var base := Vector2(22.0, 18.0)
	var hp_rect := Rect2(base, Vector2(246.0, 20.0))
	_draw_glass_panel(hp_rect.grow(2.0), Color(0.35, 0.58, 0.85, 0.85), 1.5, true)
	var hp_ratio := _player.health.get_ratio()
	var hp_col := Color(0.20, 0.86, 0.62) if hp_ratio > 0.35 else Color(0.96, 0.26, 0.36)
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * _player_hp_trail, hp_rect.size.y)), Color(1.0, 0.86, 0.42, 0.65))
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * hp_ratio, hp_rect.size.y)), hp_col)
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * hp_ratio, 6.0)), Color(1.0, 1.0, 1.0, 0.22))
	_canvas.draw_string(
		font,
		base + Vector2(9.0, 15.0),
		"HP  %d / %d" % [int(ceilf(_player.health.current_hp)), int(_player.health.max_hp)],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color.WHITE
	)

	var cds := _player.get_cooldown_state()
	var pad := CombatFeel.using_gamepad
	var k_charge := "B/RB" if pad else KeybindManager.get_action_key_label("charge")
	var k_kick := "Y/LB" if pad else (KeybindManager.get_action_key_label("interrupt") + "/右键")
	var k_spell := "LT" if pad else KeybindManager.get_action_key_label("cast_spell")
	var skills := [
		{"name": "冲锋 %d/%d" % [cds["charge_cur"], cds["charge_cap"]], "key": k_charge, "cd": cds["charge_cd"], "max": cds["charge_max"], "col": Color(0.24, 0.88, 1.0), "ready": cds["charge_cur"] > 0, "icon": "charge"},
		{"name": "打断踢", "key": k_kick, "cd": cds["kick_cd"], "max": cds["kick_max"], "col": Color(1.0, 0.86, 0.26), "ready": cds["kick_cd"] <= 0.0, "icon": "kick"},
		{"name": "击晕波", "key": k_spell, "cd": cds["spell_cd"], "max": cds["spell_max"], "col": Color(0.74, 0.46, 1.0), "ready": cds["spell_cd"] <= 0.0, "icon": "stun"},
	]

	for i in skills.size():
		var s: Dictionary = skills[i]
		var box := Rect2(base + Vector2(i * 84.0, 30.0), Vector2(78.0, 48.0))
		var cd_val: float = s["cd"]
		var cd_max: float = maxf(0.01, s["max"])
		var ready: bool = s["ready"]
		var col: Color = s["col"]

		_draw_glass_panel(box, col if ready else Color(0.32, 0.38, 0.52, 0.72), 2.0 if ready else 1.2, ready)
		if ready:
			_canvas.draw_rect(box, Color(col.r, col.g, col.b, 0.14))
		else:
			var frac := clampf(cd_val / cd_max, 0.0, 1.0)
			_canvas.draw_rect(Rect2(box.position.x, box.position.y + box.size.y * (1.0 - frac), box.size.x, box.size.y * frac), Color(0.01, 0.02, 0.06, 0.62))

		var ic := box.position + Vector2(box.size.x - 13.0, 12.0)
		var ic_col := col if ready else Color(0.45, 0.50, 0.60)
		if s["icon"] == "charge":
			_canvas.draw_polyline(PackedVector2Array([ic + Vector2(-5.0, -4.0), ic + Vector2(2.0, 0.0), ic + Vector2(-5.0, 4.0)]), ic_col, 2.0)
			_canvas.draw_polyline(PackedVector2Array([ic + Vector2(0.0, -4.0), ic + Vector2(6.0, 0.0), ic + Vector2(0.0, 4.0)]), ic_col, 2.0)
		elif s["icon"] == "kick":
			_canvas.draw_arc(ic, 5.5, -1.0, 1.0, 10, ic_col, 2.2)
		else:
			_canvas.draw_circle(ic, 4.0, Color(ic_col.r, ic_col.g, ic_col.b, 0.55))
			_canvas.draw_arc(ic, 6.0, 0.0, TAU, 16, ic_col, 1.6)

		_canvas.draw_string(font, box.position + Vector2(6.0, 17.0), s["name"], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 18.0, 11, Color.WHITE if ready else Color(0.62, 0.66, 0.74))
		var sub_txt: String = (s["key"] if cd_val <= 0.0 else "%.1fs" % cd_val)
		var sub_col := col if ready else Color(1.0, 0.74, 0.36)
		_canvas.draw_string(font, box.position + Vector2(0.0, 38.0), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 10.5, sub_col)

	var talent := CombatStats.get_talent_profile()
	var t_col: Color = talent["color"]
	var t_rect := Rect2(base + Vector2(0.0, 84.0), Vector2(246.0, 22.0))
	_draw_glass_panel(t_rect, Color(t_col.r, t_col.g, t_col.b, 0.8), 1.2)
	_canvas.draw_string(font, t_rect.position + Vector2(7.0, 15.0), "[B] %s · %s" % [talent["short"], talent["summary"]], HORIZONTAL_ALIGNMENT_LEFT, 234.0, 10.0, t_col)

	# Equipped 2 Relic slots compact strip
	var relics := CombatStats.get_equipped_relic_data()
	var next_y := 110.0
	if not relics.is_empty():
		var r_names := PackedStringArray()
		for r: RelicData in relics:
			r_names.append(r.short_name)
		var r_rect := Rect2(base + Vector2(0.0, next_y), Vector2(246.0, 20.0))
		_draw_glass_panel(r_rect, Color(0.38, 0.86, 1.0, 0.75), 1.1)
		_canvas.draw_string(font, r_rect.position + Vector2(7.0, 14.0), "圣物: " + " + ".join(r_names), HORIZONTAL_ALIGNMENT_LEFT, 234.0, 10.0, Color(0.72, 0.94, 1.0))
		next_y += 24.0

	var buff_rem: float = cds["buff_rem"]
	if buff_rem > 0.0:
		var b_rect := Rect2(base + Vector2(0.0, next_y), Vector2(246.0, 17.0))
		var bonus_pct := int(roundf((cds["buff_mult"] - 1.0) * 100.0))
		_canvas.draw_rect(b_rect, Color(0.10, 0.08, 0.03, 0.92))
		_canvas.draw_rect(Rect2(b_rect.position, Vector2(b_rect.size.x * (buff_rem / cds["buff_max"]), b_rect.size.y)), Color(1.0, 0.84, 0.24))
		_canvas.draw_rect(b_rect, Color(1.0, 0.96, 0.58), false, 1.5)
		_canvas.draw_string(font, b_rect.position + Vector2(7.0, 13.0), "★ 断法增伤 +%d%%  %.1fs" % [bonus_pct, buff_rem], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.06, 0.06, 0.08))
		next_y += 22.0

	if CombatFeel.interrupt_streak >= 2:
		var st_rect := Rect2(base + Vector2(0.0, next_y), Vector2(142.0, 20.0))
		_draw_glass_panel(st_rect, Color(1.0, 0.90, 0.32), 1.5, true)
		_canvas.draw_string(font, st_rect.position + Vector2(8.0, 14.5), "★ 连断 x%d!" % CombatFeel.interrupt_streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 11.5, Color(1.0, 0.92, 0.38))


func _draw_boss_panel(font: Font) -> void:
	if _boss == null or not is_instance_valid(_boss) or _boss.health.is_dead:
		return

	var bar_w := 500.0
	var start_x := (1280.0 - bar_w) * 0.5
	var hp_rect := Rect2(start_x, 30.0, bar_w, 20.0)

	_canvas.draw_string(font, Vector2(start_x + 1.5, 24.5), _boss.display_name, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 16, Color(0.02, 0.03, 0.06, 0.9))
	_canvas.draw_string(font, Vector2(start_x, 23.0), _boss.display_name, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 16, Color(1.0, 0.94, 0.82))

	_draw_glass_panel(hp_rect.grow(3.0), Color(0.92, 0.76, 0.42, 0.85), 1.8, true)
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * _boss_hp_trail, hp_rect.size.y)), Color(1.0, 0.72, 0.36, 0.72))
	var fill_w := hp_rect.size.x * _boss.health.get_ratio()
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(fill_w, hp_rect.size.y)), Color(0.84, 0.16, 0.34))
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(fill_w, 6.0)), Color(1.0, 0.56, 0.66, 0.35))

	var notches: Array[float] = [0.50]
	if _boss is InquisitorVaelkBoss or _boss is ArchonSingularityBoss:
		notches = [0.65, 0.30]
	for frac: float in notches:
		var mx: float = start_x + bar_w * frac
		_canvas.draw_line(Vector2(mx, hp_rect.position.y), Vector2(mx, hp_rect.end.y), Color(1.0, 0.92, 0.52, 0.9), 2.0)
		var dia := PackedVector2Array([
			Vector2(mx, hp_rect.position.y - 4.0), Vector2(mx + 4.0, hp_rect.position.y),
			Vector2(mx, hp_rect.position.y + 4.0), Vector2(mx - 4.0, hp_rect.position.y),
		])
		_canvas.draw_colored_polygon(dia, Color(1.0, 0.92, 0.55))

	var st_rect := Rect2(start_x + 42.0, 56.0, bar_w - 84.0, 9.0)
	_canvas.draw_rect(st_rect.grow(1.5), Color(0.04, 0.06, 0.12, 0.92))
	if _boss.stagger.is_staggered:
		var pulse := 0.75 + 0.25 * sin(_ui_time * 14.0)
		_canvas.draw_rect(st_rect, Color(1.0, 0.86, 0.26, pulse))
		_canvas.draw_string(font, Vector2(start_x, 79.0), "★ 破防眩晕中 — 承受 1.5x 伤害! ★", HORIZONTAL_ALIGNMENT_CENTER, bar_w, 12.5, Color(1.0, 0.90, 0.34))
	else:
		_canvas.draw_rect(Rect2(st_rect.position, Vector2(st_rect.size.x * _boss.stagger.get_ratio(), st_rect.size.y)), Color(0.88, 0.94, 1.0))
		_canvas.draw_rect(st_rect, Color(0.62, 0.72, 0.88, 0.85), false, 1.0)

	_draw_boss_master_cast_bar(font, start_x + 42.0, 82.0, bar_w - 84.0)


func _draw_boss_master_cast_bar(font: Font, x: float, y: float, w: float) -> void:
	if _boss == null or _boss.cast_bar == null:
		return
	var cb := _boss.cast_bar
	if not cb.is_casting or cb.current_spell == null:
		return

	var sp := cb.current_spell
	var rect := Rect2(x, y, w, 22.0)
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
		badge_txt = "S"
	elif sp.interruptible:
		fill_col = Color(1.0, 0.96, 0.52) if in_last_sec else (base_col if cb_mode else Color(0.22, 0.88, 1.0))
		badge_bg = base_col if cb_mode else Color(0.98, 0.82, 0.22)
		badge_txt = "!"
	else:
		fill_col = base_col if cb_mode else Color(0.96, 0.24, 0.36)
		badge_bg = base_col if cb_mode else Color(0.88, 0.18, 0.30)
		badge_txt = "X"

	_draw_glass_panel(rect.grow(2.0), fill_col.lightened(0.28), 2.0, true)
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * progress, rect.size.y)), fill_col)
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * progress, 6.0)), Color(1.0, 1.0, 1.0, 0.28))

	if (sp.interruptible or sp.requires_stun_to_interrupt) and sp.cast_time > sp.last_second_window:
		var marker_frac := clampf(sp.last_second_window / maxf(0.05, sp.cast_time), 0.0, 1.0)
		var marker_ratio := marker_frac if sp.is_channel else (1.0 - marker_frac)
		var mx := rect.position.x + rect.size.x * marker_ratio
		_canvas.draw_line(Vector2(mx, rect.position.y), Vector2(mx, rect.end.y), Color.WHITE, 2.5)

	var b_rect := Rect2(rect.position.x - 28.0, rect.position.y - 1.0, 24.0, rect.size.y + 2.0)
	_canvas.draw_rect(b_rect, badge_bg)
	_canvas.draw_string(font, b_rect.position + Vector2(0.0, 17.0), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, b_rect.size.x, 14, Color(0.06, 0.08, 0.12))

	_canvas.draw_string(font, rect.position + Vector2(9.0, 16.0), sp.display_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 62.0, 12.5, Color(0.05, 0.07, 0.12) if progress > 0.35 else Color.WHITE)
	_canvas.draw_string(font, rect.position + Vector2(0.0, 16.0), "%.1fs  " % rem, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x, 12.5, Color.WHITE)


func _draw_mode_panel(font: Font) -> void:
	var diff := CombatStats.get_difficulty_profile()
	var panel := Rect2(920.0, 18.0, 338.0, 62.0)
	_draw_glass_panel(panel, diff["color"], 1.5, true)
	_canvas.draw_string(font, panel.position + Vector2(10.0, 19.0), "[%s] %s" % [diff["name"], _mode_label], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, diff["color"])
	_canvas.draw_string(font, panel.position + Vector2(10.0, 37.0), "[0]木桩 [1-6]单挑Boss [7]6连战 [Esc]菜单", HORIZONTAL_ALIGNMENT_LEFT, -1, 10.5, Color(0.84, 0.90, 0.98))
	_canvas.draw_string(font, panel.position + Vector2(10.0, 54.0), "青金踢 · 紫条晕 · 红条躲 · [Tab]难度 [B]流派", HORIZONTAL_ALIGNMENT_LEFT, -1, 10.5, Color(1.0, 0.88, 0.36))

	var stats := CombatStats.get_summary()
	var stat_panel := Rect2(920.0, 86.0, 338.0, 44.0)
	_draw_glass_panel(stat_panel, Color(0.26, 0.38, 0.58, 0.72), 1.0)
	_canvas.draw_string(font, stat_panel.position + Vector2(10.0, 17.0), "DPS: %.1f  用时: %.1fs  受击: %d  失误: %d" % [stats["dps"], stats["elapsed_time"], stats["times_damaged"], stats["mechanic_failures"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.38, 0.92, 1.0))
	_canvas.draw_string(font, stat_panel.position + Vector2(10.0, 35.0), "打断:%d(%.0f%%) 压哨:%d 踩圈:%d 撞柱:%d 拉线:%d" % [stats["interrupts_succeeded"], stats["interrupt_rate"] * 100.0, stats["last_second_interrupts"], stats["soaks_completed"], stats["pillar_crashes"], stats["tethers_broken"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 10.0, Color(1.0, 0.86, 0.38))

	# Active Mythic+ Affixes strip
	if not CombatStats.active_affixes.is_empty():
		var af_panel := Rect2(910.0, 134.0, 350.0, 22.0)
		_canvas.draw_rect(af_panel, Color(0.14, 0.07, 0.06, 0.88))
		_canvas.draw_rect(af_panel, Color(1.0, 0.56, 0.22, 0.9), false, 1.2)
		_canvas.draw_string(font, af_panel.position + Vector2(10.0, 15.0), "[V] 词缀: %s" % AffixConfig.format_affix_names(CombatStats.active_affixes), HORIZONTAL_ALIGNMENT_LEFT, 332.0, 10.5, Color(1.0, 0.78, 0.36))


func _draw_controls_footer(font: Font) -> void:
	var strip := Rect2(70.0, 686.0, 1140.0, 24.0)
	_draw_glass_panel(strip, Color(0.28, 0.42, 0.64, 0.55), 1.0)
	var footer_txt := ""
	if CombatFeel.using_gamepad:
		footer_txt = "[手柄模式] 左摇杆 移动/瞄准  |  A 跳跃  |  X/RT 射击  |  B/RB 冲锋  |  Y/LB 踢青金  |  LT 击晕破紫  |  Start 重开  |  F11 全屏"
	else:
		var ml := KeybindManager.get_action_key_label("move_left")
		var mr := KeybindManager.get_action_key_label("move_right")
		var jmp := KeybindManager.get_action_key_label("jump")
		var sht := KeybindManager.get_action_key_label("shoot")
		var chg := KeybindManager.get_action_key_label("charge")
		var kik := KeybindManager.get_action_key_label("interrupt")
		var spl := KeybindManager.get_action_key_label("cast_spell")
		footer_txt = "%s/%s 移动 | %s 跳 | %s/左键 射击 | %s 冲锋 | %s/右键 踢青金 | %s 击晕破紫 | V 词缀 | Tab 难度 | B 流派 | Esc 暂停与改键" % [ml, mr, jmp, sht, chg, kik, spl]
	_canvas.draw_string(
		font,
		strip.position + Vector2(0.0, 16.0),
		footer_txt,
		HORIZONTAL_ALIGNMENT_CENTER,
		strip.size.x,
		10.2,
		Color(0.84, 0.90, 0.98)
	)


func _draw_web_audio_hint(font: Font) -> void:
	if CombatFeel.web_audio_unlocked:
		return
	var pill := Rect2(440.0, 650.0, 400.0, 26.0)
	_draw_glass_panel(pill, Color(1.0, 0.86, 0.30, 0.9), 1.5)
	_canvas.draw_string(font, pill.position + Vector2(0.0, 17.5), "点击画面或按任意键激活网页音效与输入", HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 11.5, Color(1.0, 0.92, 0.48))


func _draw_center_banner(font: Font) -> void:
	if _banner_title.is_empty():
		return
	var is_death := _banner_title.contains("阵亡")
	var recap_lines: Array[String] = CombatStats.get_death_recap(4) if is_death else CombatStats.get_combat_highlights()
	var box_h := 178.0 + float(recap_lines.size()) * 21.0
	var box := Rect2(260.0, 176.0, 760.0, box_h)
	var border_col := Color(1.0, 0.34, 0.44) if is_death else Color(0.35, 0.88, 1.0)
	_draw_glass_panel(box, border_col, 2.5, true)
	_canvas.draw_string(font, box.position + Vector2(0.0, 42.0), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25, Color(1.0, 0.44, 0.48) if is_death else Color(1.0, 0.90, 0.38))
	_canvas.draw_string(font, box.position + Vector2(0.0, 74.0), _banner_sub, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13.0, Color.WHITE)

	var stats := CombatStats.get_summary()
	var summary_line := "[%s|%s] 评级[%s] | %.1fs | DPS %.1f | 打断%.0f%%(压哨%d 漏断%d) | 机制:%d | 受击%d" % [
		stats["difficulty_name"],
		stats["talent_name"],
		stats["grade"],
		stats["elapsed_time"],
		stats["dps"],
		stats["interrupt_rate"] * 100.0,
		stats["last_second_interrupts"],
		stats["missed_interrupts"],
		stats["soaks_completed"] + stats["pillar_crashes"] + stats["tethers_broken"],
		stats["times_damaged"],
	]
	_canvas.draw_string(font, box.position + Vector2(0.0, 108.0), summary_line, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 11.2, Color(0.45, 0.94, 1.0))

	# WarcraftLogs / Details!-style Recap sub-panel
	var log_rect := Rect2(box.position.x + 28.0, box.position.y + 126.0, box.size.x - 56.0, box_h - 144.0)
	_draw_glass_panel(log_rect, Color(border_col.r, border_col.g, border_col.b, 0.60), 1.2)
	var header_txt := "死因复盘 // DEATH RECAP（最近关键承伤与漏断）" if is_death else "团本战斗复盘 // COMBAT LOG"
	_canvas.draw_string(font, log_rect.position + Vector2(12.0, 18.0), header_txt, HORIZONTAL_ALIGNMENT_LEFT, log_rect.size.x - 24.0, 11.5, Color(1.0, 0.86, 0.36))
	for i in range(recap_lines.size()):
		var l_col := Color(1.0, 0.68, 0.72) if is_death else Color(0.84, 0.92, 1.0)
		_canvas.draw_string(font, log_rect.position + Vector2(12.0, 40.0 + float(i) * 20.0), recap_lines[i], HORIZONTAL_ALIGNMENT_LEFT, log_rect.size.x - 24.0, 11.2, l_col)
