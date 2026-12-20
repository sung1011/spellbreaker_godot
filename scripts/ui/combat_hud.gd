class_name CombatHUD
extends CanvasLayer

var _player: PlayerController = null
var _boss: EnemyBase = null
var _mode_label: String = "连战试炼 (精英 -> 双阶段大Boss)"
var _banner_title: String = ""
var _banner_sub: String = ""
var _canvas: Control = null
var _flash_color: Color = Color(0.24, 0.9, 1.0, 0.0)
var _flash_timer: float = 0.0
var _flash_duration: float = 0.24


func _ready() -> void:
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)

	GameEvents.boss_registered.connect(_on_boss_registered)
	GameEvents.boss_unregistered.connect(_on_boss_unregistered)
	GameEvents.screen_flash_requested.connect(_on_screen_flash_requested)


func bind_player(player: PlayerController) -> void:
	_player = player


func set_mode_label(label: String) -> void:
	_mode_label = label


func show_banner(title: String, subtitle: String) -> void:
	_banner_title = title
	_banner_sub = subtitle


func clear_banner() -> void:
	_banner_title = ""
	_banner_sub = ""


func _on_screen_flash_requested(color: Color, duration: float) -> void:
	_flash_color = color
	_flash_duration = maxf(0.05, duration)
	_flash_timer = _flash_duration


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
	if _canvas != null:
		_canvas.queue_redraw()


func _on_boss_registered(boss: Node2D) -> void:
	if boss is EnemyBase:
		_boss = boss as EnemyBase


func _on_boss_unregistered(boss: Node2D) -> void:
	if _boss == boss:
		_boss = null


func _on_canvas_draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return

	_draw_screen_edge_flash()
	_draw_player_panel(font)
	_draw_boss_panel(font)
	_draw_mode_panel(font)
	_draw_controls_footer(font)
	_draw_web_audio_hint(font)
	_draw_center_banner(font)


func _draw_screen_edge_flash() -> void:
	if _flash_timer <= 0.0:
		return
	var frac := clampf(_flash_timer / maxf(0.01, _flash_duration), 0.0, 1.0)
	var alpha := _flash_color.a * (frac * frac)
	var edge := Color(_flash_color.r, _flash_color.g, _flash_color.b, alpha)
	var border := Color(_flash_color.r, _flash_color.g, _flash_color.b, minf(0.95, alpha * 2.2))
	var thickness := 26.0 * (0.65 + 0.35 * frac)
	_canvas.draw_rect(Rect2(0.0, 0.0, 1280.0, thickness), edge)
	_canvas.draw_rect(Rect2(0.0, 720.0 - thickness, 1280.0, thickness), edge)
	_canvas.draw_rect(Rect2(0.0, thickness, thickness, 720.0 - thickness * 2.0), edge)
	_canvas.draw_rect(Rect2(1280.0 - thickness, thickness, thickness, 720.0 - thickness * 2.0), edge)
	_canvas.draw_rect(Rect2(2.0, 2.0, 1276.0, 716.0), border, false, 4.0)


func _draw_player_panel(font: Font) -> void:
	if _player == null or not is_instance_valid(_player):
		return

	var base := Vector2(22.0, 20.0)
	# Player HP bar
	var hp_rect := Rect2(base, Vector2(236.0, 18.0))
	_canvas.draw_rect(hp_rect.grow(2.0), Color(0.05, 0.07, 0.12, 0.9))
	var hp_ratio := _player.health.get_ratio()
	var hp_col := Color(0.22, 0.86, 0.56) if hp_ratio > 0.35 else Color(0.96, 0.28, 0.36)
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * hp_ratio, hp_rect.size.y)), hp_col)
	_canvas.draw_rect(hp_rect, Color(0.75, 0.85, 0.98, 0.8), false, 1.5)
	_canvas.draw_string(
		font,
		base + Vector2(8.0, 14.0),
		"HP  %d / %d" % [int(ceilf(_player.health.current_hp)), int(_player.health.max_hp)],
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		Color.WHITE
	)

	# 3 Cooldown skill boxes (auto-switches between Keyboard/Mouse & Gamepad icons + live custom keybinds)
	var cds := _player.get_cooldown_state()
	var pad := CombatFeel.using_gamepad
	var k_charge := "B/RB" if pad else KeybindManager.get_action_key_label("charge")
	var k_kick := "Y/LB" if pad else (KeybindManager.get_action_key_label("interrupt") + "/右键")
	var k_spell := "LT" if pad else KeybindManager.get_action_key_label("cast_spell")
	var skills := [
		{"name": "冲锋 %d/%d" % [cds["charge_cur"], cds["charge_cap"]], "key": k_charge, "cd": cds["charge_cd"], "max": cds["charge_max"], "col": Color(0.24, 0.85, 1.0), "ready": cds["charge_cur"] > 0},
		{"name": "打断踢", "key": k_kick, "cd": cds["kick_cd"], "max": cds["kick_max"], "col": Color(1.0, 0.84, 0.24), "ready": cds["kick_cd"] <= 0.0},
		{"name": "击晕波", "key": k_spell, "cd": cds["spell_cd"], "max": cds["spell_max"], "col": Color(0.72, 0.45, 1.0), "ready": cds["spell_cd"] <= 0.0},
	]

	for i in skills.size():
		var s: Dictionary = skills[i]
		var box := Rect2(base + Vector2(i * 82.0, 28.0), Vector2(74.0, 44.0))
		var cd_val: float = s["cd"]
		var cd_max: float = maxf(0.01, s["max"])
		var ready: bool = s["ready"]
		var col: Color = s["col"]

		_canvas.draw_rect(box, Color(0.07, 0.09, 0.16, 0.92))
		if ready:
			_canvas.draw_rect(box, Color(col.r, col.g, col.b, 0.22))
			_canvas.draw_rect(box, col, false, 2.0)
		else:
			var frac := clampf(cd_val / cd_max, 0.0, 1.0)
			_canvas.draw_rect(Rect2(box.position.x, box.position.y + box.size.y * (1.0 - frac), box.size.x, box.size.y * frac), Color(0.0, 0.0, 0.0, 0.55))
			_canvas.draw_rect(box, Color(0.4, 0.46, 0.58, 0.7), false, 1.5)

		_canvas.draw_string(font, box.position + Vector2(0.0, 16.0), s["name"], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 11, Color.WHITE if ready else Color(0.62, 0.66, 0.74))
		var sub_txt: String = (s["key"] if cd_val <= 0.0 else "%.1fs" % cd_val)
		var sub_col := col if ready else Color(1.0, 0.72, 0.35)
		_canvas.draw_string(font, box.position + Vector2(0.0, 34.0), sub_txt, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 11, sub_col)

	# Active Talent Build badge beneath skill boxes
	var talent := CombatStats.get_talent_profile()
	var t_col: Color = talent["color"]
	var t_rect := Rect2(base + Vector2(0.0, 78.0), Vector2(236.0, 22.0))
	_canvas.draw_rect(t_rect, Color(0.06, 0.08, 0.14, 0.85))
	_canvas.draw_rect(t_rect, Color(t_col.r, t_col.g, t_col.b, 0.85), false, 1.2)
	_canvas.draw_string(font, t_rect.position + Vector2(6.0, 15.0), "[B] %s: %s" % [talent["short"], talent["summary"]], HORIZONTAL_ALIGNMENT_LEFT, 226.0, 10.0, t_col)

	# Equipped 2 Relic slots compact strip
	var relics := CombatStats.get_equipped_relic_data()
	var next_y := 105.0
	if not relics.is_empty():
		var r_names := PackedStringArray()
		for r: RelicData in relics:
			r_names.append(r.short_name)
		var r_rect := Rect2(base + Vector2(0.0, next_y), Vector2(236.0, 19.0))
		_canvas.draw_rect(r_rect, Color(0.06, 0.08, 0.14, 0.82))
		_canvas.draw_rect(r_rect, Color(0.38, 0.86, 1.0, 0.7), false, 1.0)
		_canvas.draw_string(font, r_rect.position + Vector2(6.0, 13.5), "圣物: " + " + ".join(r_names), HORIZONTAL_ALIGNMENT_LEFT, 226.0, 10.0, Color(0.68, 0.94, 1.0))
		next_y += 23.0

	# Interrupt Damage Buff Bar + Consecutive Interrupt Streak Badge
	var buff_rem: float = cds["buff_rem"]
	if buff_rem > 0.0:
		var b_rect := Rect2(base + Vector2(0.0, next_y), Vector2(236.0, 16.0))
		var bonus_pct := int(roundf((cds["buff_mult"] - 1.0) * 100.0))
		_canvas.draw_rect(b_rect, Color(0.1, 0.09, 0.04, 0.9))
		_canvas.draw_rect(Rect2(b_rect.position, Vector2(b_rect.size.x * (buff_rem / cds["buff_max"]), b_rect.size.y)), Color(1.0, 0.82, 0.22))
		_canvas.draw_rect(b_rect, Color(1.0, 0.95, 0.55), false, 1.5)
		_canvas.draw_string(font, b_rect.position + Vector2(6.0, 12.5), "断法增伤 +%d%%  %.1fs" % [bonus_pct, buff_rem], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.06, 0.06, 0.08))
		next_y += 22.0

	if CombatFeel.interrupt_streak >= 2:
		var st_rect := Rect2(base + Vector2(0.0, next_y), Vector2(138.0, 20.0))
		_canvas.draw_rect(st_rect, Color(0.12, 0.09, 0.03, 0.9))
		_canvas.draw_rect(st_rect, Color(1.0, 0.90, 0.32), false, 1.5)
		_canvas.draw_string(font, st_rect.position + Vector2(8.0, 14.5), "★ 连断 x%d!" % CombatFeel.interrupt_streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 11.5, Color(1.0, 0.92, 0.38))


func _draw_boss_panel(font: Font) -> void:
	if _boss == null or not is_instance_valid(_boss) or _boss.health.is_dead:
		return

	var bar_w := 480.0
	var start_x := (1280.0 - bar_w) * 0.5
	var hp_rect := Rect2(start_x, 28.0, bar_w, 18.0)

	_canvas.draw_string(font, Vector2(start_x, 22.0), _boss.display_name, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 15, Color(0.95, 0.92, 1.0))
	_canvas.draw_rect(hp_rect.grow(2.0), Color(0.06, 0.07, 0.12, 0.92))
	_canvas.draw_rect(Rect2(hp_rect.position, Vector2(hp_rect.size.x * _boss.health.get_ratio(), hp_rect.size.y)), Color(0.86, 0.2, 0.38))
	# Phase threshold markers (65% & 30% for 3-phase Vaelk/Archon; 50% for 2-phase bosses)
	if _boss is InquisitorVaelkBoss or _boss is ArchonSingularityBoss:
		for frac: float in [0.65, 0.30]:
			var mx: float = start_x + bar_w * frac
			_canvas.draw_line(Vector2(mx, hp_rect.position.y), Vector2(mx, hp_rect.end.y), Color(1.0, 0.92, 0.5, 0.85), 2.0)
	else:
		var mid_x := start_x + bar_w * 0.5
		_canvas.draw_line(Vector2(mid_x, hp_rect.position.y), Vector2(mid_x, hp_rect.end.y), Color(1.0, 0.92, 0.5, 0.85), 2.0)
	_canvas.draw_rect(hp_rect, Color(0.88, 0.72, 0.98, 0.85), false, 1.5)

	# Stagger (破防) bar underneath
	var st_rect := Rect2(start_x + 40.0, 50.0, bar_w - 80.0, 9.0)
	_canvas.draw_rect(st_rect.grow(1.5), Color(0.06, 0.07, 0.12, 0.9))
	if _boss.stagger.is_staggered:
		_canvas.draw_rect(st_rect, Color(1.0, 0.84, 0.24))
		_canvas.draw_string(font, Vector2(start_x, 73.0), "★ 破防眩晕中 — 承受 1.5x 伤害! ★", HORIZONTAL_ALIGNMENT_CENTER, bar_w, 12, Color(1.0, 0.88, 0.3))
	else:
		_canvas.draw_rect(Rect2(st_rect.position, Vector2(st_rect.size.x * _boss.stagger.get_ratio(), st_rect.size.y)), Color(0.88, 0.93, 1.0))
		_canvas.draw_rect(st_rect, Color(0.65, 0.72, 0.85, 0.8), false, 1.0)

	# Master Boss Cast Bar Mirror directly below Stagger bar (high peripheral readability!)
	_draw_boss_master_cast_bar(font, start_x + 40.0, 78.0, bar_w - 80.0)


func _draw_boss_master_cast_bar(font: Font, x: float, y: float, w: float) -> void:
	if _boss == null or _boss.cast_bar == null:
		return
	var cb := _boss.cast_bar
	if not cb.is_casting or cb.current_spell == null:
		return

	var sp := cb.current_spell
	var rect := Rect2(x, y, w, 20.0)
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

	_canvas.draw_rect(rect.grow(2.0), Color(0.05, 0.07, 0.12, 0.94))
	_canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x * progress, rect.size.y)), fill_col)

	# 0.35s Last-Second Kick marker line
	if (sp.interruptible or sp.requires_stun_to_interrupt) and sp.cast_time > sp.last_second_window:
		var marker_frac := clampf(sp.last_second_window / maxf(0.05, sp.cast_time), 0.0, 1.0)
		var marker_ratio := marker_frac if sp.is_channel else (1.0 - marker_frac)
		var mx := rect.position.x + rect.size.x * marker_ratio
		_canvas.draw_line(Vector2(mx, rect.position.y), Vector2(mx, rect.end.y), Color.WHITE, 2.5)

	_canvas.draw_rect(rect, fill_col.lightened(0.25), false, 2.0)

	# Left Tier Badge
	var b_rect := Rect2(rect.position.x - 26.0, rect.position.y - 1.0, 22.0, rect.size.y + 2.0)
	_canvas.draw_rect(b_rect, badge_bg)
	_canvas.draw_string(font, b_rect.position + Vector2(0.0, 16.0), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, b_rect.size.x, 14, Color(0.06, 0.08, 0.12))

	# Spell name & countdown
	_canvas.draw_string(font, rect.position + Vector2(8.0, 15.0), sp.display_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 62.0, 12, Color(0.05, 0.07, 0.12) if progress > 0.35 else Color.WHITE)
	_canvas.draw_string(font, rect.position + Vector2(0.0, 15.0), "%.1fs  " % rem, HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x, 12, Color.WHITE)


func _draw_mode_panel(font: Font) -> void:
	var diff := CombatStats.get_difficulty_profile()
	var panel := Rect2(910.0, 18.0, 350.0, 62.0)
	_canvas.draw_rect(panel, Color(0.06, 0.08, 0.14, 0.84))
	_canvas.draw_rect(panel, diff["color"], false, 1.5)
	_canvas.draw_string(font, panel.position + Vector2(10.0, 18.0), "[%s] %s" % [diff["name"], _mode_label], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, diff["color"])
	_canvas.draw_string(font, panel.position + Vector2(10.0, 36.0), "[0]木桩 [1-6]单挑Boss [7]6连战 [Tab]难度", HORIZONTAL_ALIGNMENT_LEFT, -1, 10.5, Color(0.82, 0.88, 0.96))
	_canvas.draw_string(font, panel.position + Vector2(10.0, 53.0), "[Tab]切难度 | [B]切流派 | 青金踢 紫晕 红躲", HORIZONTAL_ALIGNMENT_LEFT, -1, 10.5, Color(1.0, 0.86, 0.35))

	# Live MMO CombatStats telemetry strip
	var stats := CombatStats.get_summary()
	var stat_panel := Rect2(910.0, 86.0, 350.0, 44.0)
	_canvas.draw_rect(stat_panel, Color(0.06, 0.08, 0.14, 0.78))
	_canvas.draw_rect(stat_panel, Color(0.24, 0.34, 0.52, 0.65), false, 1.0)
	_canvas.draw_string(font, stat_panel.position + Vector2(10.0, 17.0), "DPS: %.1f  用时: %.1fs  受击: %d  失误: %d" % [stats["dps"], stats["elapsed_time"], stats["times_damaged"], stats["mechanic_failures"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.35, 0.9, 1.0))
	_canvas.draw_string(font, stat_panel.position + Vector2(10.0, 35.0), "打断:%d(%.0f%%) 压哨:%d 踩圈:%d 撞柱:%d 拉线:%d" % [stats["interrupts_succeeded"], stats["interrupt_rate"] * 100.0, stats["last_second_interrupts"], stats["soaks_completed"], stats["pillar_crashes"], stats["tethers_broken"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 10.0, Color(1.0, 0.85, 0.35))

	# Active Mythic+ Affixes strip
	if not CombatStats.active_affixes.is_empty():
		var af_panel := Rect2(910.0, 134.0, 350.0, 22.0)
		_canvas.draw_rect(af_panel, Color(0.14, 0.07, 0.06, 0.88))
		_canvas.draw_rect(af_panel, Color(1.0, 0.56, 0.22, 0.9), false, 1.2)
		_canvas.draw_string(font, af_panel.position + Vector2(10.0, 15.0), "[V] 词缀: %s" % AffixConfig.format_affix_names(CombatStats.active_affixes), HORIZONTAL_ALIGNMENT_LEFT, 332.0, 10.5, Color(1.0, 0.78, 0.36))


func _draw_controls_footer(font: Font) -> void:
	var strip := Rect2(70.0, 686.0, 1140.0, 24.0)
	_canvas.draw_rect(strip, Color(0.05, 0.07, 0.12, 0.78))
	var footer_txt := ""
	if CombatFeel.using_gamepad:
		footer_txt = "[手柄模式] 左摇杆 移动/瞄准 | A 跳跃 | X/RT 射击 | B/RB 冲锋 | Y/LB 踢青金 | LT 击晕破紫 | Start 重开 | F11 全屏 | Esc 暂停"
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
		Color(0.78, 0.84, 0.94)
	)


func _draw_web_audio_hint(font: Font) -> void:
	if CombatFeel.web_audio_unlocked:
		return
	var pill := Rect2(440.0, 650.0, 400.0, 26.0)
	_canvas.draw_rect(pill, Color(0.07, 0.10, 0.18, 0.92))
	_canvas.draw_rect(pill, Color(1.0, 0.86, 0.30, 0.9), false, 1.5)
	_canvas.draw_string(font, pill.position + Vector2(0.0, 17.5), "点击画面或按任意键激活网页音效与输入", HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 11.5, Color(1.0, 0.92, 0.48))


func _draw_center_banner(font: Font) -> void:
	if _banner_title.is_empty():
		return
	var is_death := _banner_title.contains("阵亡")
	var recap_lines: Array[String] = CombatStats.get_death_recap(4) if is_death else CombatStats.get_combat_highlights()
	var box_h := 178.0 + float(recap_lines.size()) * 21.0
	var box := Rect2(260.0, 176.0, 760.0, box_h)
	var border_col := Color(1.0, 0.34, 0.44) if is_death else Color(0.35, 0.88, 1.0)
	_canvas.draw_rect(box, Color(0.05, 0.07, 0.13, 0.95))
	_canvas.draw_rect(box, border_col, false, 2.5)
	_canvas.draw_string(font, box.position + Vector2(0.0, 42.0), _banner_title, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 25, Color(1.0, 0.44, 0.48) if is_death else Color(1.0, 0.9, 0.38))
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
	_canvas.draw_rect(log_rect, Color(0.07, 0.10, 0.17, 0.92))
	_canvas.draw_rect(log_rect, Color(border_col.r, border_col.g, border_col.b, 0.55), false, 1.2)
	var header_txt := "死因复盘 // DEATH RECAP（最近关键承伤与漏断）" if is_death else "团本战斗复盘 // COMBAT LOG"
	_canvas.draw_string(font, log_rect.position + Vector2(12.0, 18.0), header_txt, HORIZONTAL_ALIGNMENT_LEFT, log_rect.size.x - 24.0, 11.5, Color(1.0, 0.86, 0.36))
	for i in range(recap_lines.size()):
		var l_col := Color(1.0, 0.68, 0.72) if is_death else Color(0.84, 0.92, 1.0)
		_canvas.draw_string(font, log_rect.position + Vector2(12.0, 40.0 + float(i) * 20.0), recap_lines[i], HORIZONTAL_ALIGNMENT_LEFT, log_rect.size.x - 24.0, 11.2, l_col)
