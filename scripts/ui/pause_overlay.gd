class_name PauseOverlay
extends CanvasLayer
## High-craft Dark-Arcane Glass Pause, Settings & Keybind Overlay (Esc).

signal resume_requested()
signal restart_requested()
signal phase_jump_requested()
signal difficulty_cycled()
signal talent_cycled()
signal aim_toggled()
signal shake_toggled()
signal colorblind_toggled()
signal sfx_toggled()
signal bgm_toggled()
signal return_to_lobby_requested()

var is_open: bool = false
var selected_idx: int = 0
var in_keybind_menu: bool = false
var capturing_action: String = ""
var _canvas: Control
var _item_rects: Array[Rect2] = []
var _keybind_rects: Array[Rect2] = []


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)
	visible = false

	for i in range(12):
		_item_rects.append(Rect2(400.0, 114.0 + float(i) * 44.0, 480.0, 36.0))
	for i in range(KeybindManager.REBINDABLE_ACTIONS.size() + 2):
		_keybind_rects.append(Rect2(380.0, 148.0 + float(i) * 48.0, 520.0, 40.0))


func open_menu() -> void:
	if is_open:
		return
	is_open = true
	in_keybind_menu = false
	capturing_action = ""
	selected_idx = 0
	visible = true
	get_tree().paused = true
	SfxSynth.play(&"ui_click", 0.02, -4.0)
	_canvas.queue_redraw()


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	in_keybind_menu = false
	capturing_action = ""
	visible = false
	get_tree().paused = false
	SfxSynth.play(&"ui_click", 0.02, -5.0)
	_canvas.queue_redraw()


func toggle_menu() -> void:
	if is_open:
		close_menu()
	else:
		open_menu()


func _input(event: InputEvent) -> void:
	if not is_open:
		return

	if not capturing_action.is_empty():
		if event is InputEventKey and event.pressed and not event.echo:
			var kev := event as InputEventKey
			if kev.physical_keycode != KEY_ESCAPE:
				if KeybindManager.rebind_action_key(capturing_action, kev.physical_keycode):
					SaveManager.save_keybind(capturing_action, kev.physical_keycode)
					SfxSynth.play(&"interrupt", 0.03, -2.0)
			capturing_action = ""
			_canvas.queue_redraw()
			get_viewport().set_input_as_handled()
		return

	var active_rects: Array[Rect2] = _keybind_rects if in_keybind_menu else _item_rects
	if event is InputEventMouseMotion:
		var mpos := (event as InputEventMouseMotion).position
		for i in range(active_rects.size()):
			if active_rects[i].has_point(mpos) and selected_idx != i:
				selected_idx = i
				SfxSynth.play(&"ui_hover", 0.03, -6.0)
				_canvas.queue_redraw()
				return
	elif event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.physical_keycode == KEY_ESCAPE:
			if in_keybind_menu:
				in_keybind_menu = false
				selected_idx = 0
				SfxSynth.play(&"ui_click", 0.02, -4.0)
				_canvas.queue_redraw()
			else:
				close_menu()
				resume_requested.emit()
			get_viewport().set_input_as_handled()
		elif kev.physical_keycode == KEY_UP or kev.physical_keycode == KEY_W:
			selected_idx = posmod(selected_idx - 1, active_rects.size())
			SfxSynth.play(&"ui_hover", 0.03, -6.0)
			_canvas.queue_redraw()
			get_viewport().set_input_as_handled()
		elif kev.physical_keycode == KEY_DOWN or kev.physical_keycode == KEY_S:
			selected_idx = posmod(selected_idx + 1, active_rects.size())
			SfxSynth.play(&"ui_hover", 0.03, -6.0)
			_canvas.queue_redraw()
			get_viewport().set_input_as_handled()
		elif kev.physical_keycode == KEY_ENTER or kev.physical_keycode == KEY_KP_ENTER or kev.physical_keycode == KEY_SPACE:
			if in_keybind_menu:
				_activate_keybind_item(selected_idx)
			else:
				_activate_item(selected_idx)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mpos := (event as InputEventMouseButton).position
		for i in range(active_rects.size()):
			if active_rects[i].has_point(mpos):
				selected_idx = i
				if in_keybind_menu:
					_activate_keybind_item(i)
				else:
					_activate_item(i)
				get_viewport().set_input_as_handled()
				return


func _activate_item(idx: int) -> void:
	SfxSynth.play(&"ui_click", 0.02, -3.0)
	match idx:
		0:
			close_menu()
			resume_requested.emit()
		1:
			close_menu()
			restart_requested.emit()
		2:
			close_menu()
			phase_jump_requested.emit()
		3:
			difficulty_cycled.emit()
			_canvas.queue_redraw()
		4:
			talent_cycled.emit()
			_canvas.queue_redraw()
		5:
			aim_toggled.emit()
			_canvas.queue_redraw()
		6:
			shake_toggled.emit()
			_canvas.queue_redraw()
		7:
			colorblind_toggled.emit()
			_canvas.queue_redraw()
		8:
			sfx_toggled.emit()
			_canvas.queue_redraw()
		9:
			bgm_toggled.emit()
			_canvas.queue_redraw()
		10:
			in_keybind_menu = true
			selected_idx = 0
			_canvas.queue_redraw()
		11:
			close_menu()
			return_to_lobby_requested.emit()


func _activate_keybind_item(idx: int) -> void:
	SfxSynth.play(&"ui_click", 0.02, -3.0)
	var count := KeybindManager.REBINDABLE_ACTIONS.size()
	if idx < count:
		capturing_action = str(KeybindManager.REBINDABLE_ACTIONS[idx]["action"])
		_canvas.queue_redraw()
	elif idx == count:
		SaveManager.reset_keybinds()
		SfxSynth.play(&"charge", 0.03, -2.0)
		_canvas.queue_redraw()
	else:
		in_keybind_menu = false
		selected_idx = 10
		_canvas.queue_redraw()


func _draw_bevel_panel(rect: Rect2, bg: Color, border: Color, bw: float = 1.6, corners: bool = false) -> void:
	_canvas.draw_rect(Rect2(rect.position + Vector2(2.0, 3.0), rect.size), Color(0.01, 0.02, 0.05, 0.56))
	_canvas.draw_rect(rect, bg)
	_canvas.draw_rect(Rect2(rect.position.x + 1.0, rect.position.y + 1.0, rect.size.x - 2.0, minf(16.0, rect.size.y * 0.36)), Color(1.0, 1.0, 1.0, 0.055))
	_canvas.draw_rect(rect, border, false, bw)
	if corners:
		var c := border.lightened(0.28)
		var l := 8.0
		var p := rect.position
		var e := rect.end
		_canvas.draw_line(p, p + Vector2(l, 0.0), c, 2.2)
		_canvas.draw_line(p, p + Vector2(0.0, l), c, 2.2)
		_canvas.draw_line(Vector2(e.x, p.y), Vector2(e.x - l, p.y), c, 2.2)
		_canvas.draw_line(Vector2(e.x, p.y), Vector2(e.x, p.y + l), c, 2.2)
		_canvas.draw_line(Vector2(p.x, e.y), Vector2(p.x + l, e.y), c, 2.2)
		_canvas.draw_line(Vector2(p.x, e.y), Vector2(p.x, e.y - l), c, 2.2)
		_canvas.draw_line(e, e - Vector2(l, 0.0), c, 2.2)
		_canvas.draw_line(e, e - Vector2(0.0, l), c, 2.2)


func _on_draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	if font == null:
		return

	_canvas.draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.015, 0.022, 0.05, 0.78))
	var panel := Rect2(348.0, 32.0, 584.0, 654.0)
	_draw_bevel_panel(panel, Color(0.045, 0.065, 0.125, 0.96), Color(0.92, 0.76, 0.40, 0.90), 2.2, true)
	_canvas.draw_line(panel.position + Vector2(36.0, 70.0), panel.position + Vector2(panel.size.x - 36.0, 70.0), Color(1.0, 0.84, 0.36, 0.42), 1.2)

	if in_keybind_menu:
		_draw_keybind_menu(font, panel)
		return

	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 34.0), "暂停与设置  //  PAUSED & SETTINGS", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 19.0, Color(1.0, 0.90, 0.38))
	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 56.0), "鼠标悬停或上下键选择  ·  点击 / Enter 切换  ·  Esc 继续", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 10.8, Color(0.72, 0.82, 0.94))

	var diff := CombatStats.get_difficulty_profile()
	var talent := CombatStats.get_talent_profile()
	var free_aim := bool(SaveManager.get_setting("free_mouse_aim", false))
	var items := [
		["继续战斗", "Esc", Color(0.36, 0.94, 0.72)],
		["重新开始当前试炼", "R", Color(0.36, 0.90, 1.0)],
		["阶段练习：直跳 P2 / P3", "P", Color(1.0, 0.80, 0.28)],
		["试炼难度（切换并重开）", str(diff["name"]), diff["color"]],
		["战斗流派", str(talent["name"]), talent["color"]],
		["瞄准模式 (F)", "360° 鼠标" if free_aim else "8向 跑轰", Color(0.45, 0.92, 1.0)],
		["屏幕震动与后处理冲击", "开启" if SaveManager.is_screen_shake_enabled() else "关闭", Color(0.36, 0.94, 0.72) if SaveManager.is_screen_shake_enabled() else Color(0.60, 0.66, 0.78)],
		["色盲高对比读条", "开启" if SaveManager.is_colorblind_palette() else "关闭", Color(1.0, 0.86, 0.34) if SaveManager.is_colorblind_palette() else Color(0.60, 0.66, 0.78)],
		["音效 SFX", "静音" if SfxSynth.muted else "开启", Color(0.60, 0.66, 0.78) if SfxSynth.muted else Color(0.36, 0.94, 0.72)],
		["音乐 BGM (M)", "静音" if BgmSynth.muted else "开启", Color(0.60, 0.66, 0.78) if BgmSynth.muted else Color(0.36, 0.94, 0.72)],
		["自定义键位设置", "键鼠改键 →", Color(1.0, 0.88, 0.36)],
		["返回试炼大厅", "大厅", Color(1.0, 0.48, 0.56)],
	]

	for i in range(items.size()):
		var rect: Rect2 = _item_rects[i]
		var sel := (selected_idx == i)
		var border := Color(1.0, 0.88, 0.36) if sel else Color(0.28, 0.38, 0.56, 0.65)
		var bg := Color(0.11, 0.16, 0.28, 0.96) if sel else Color(0.06, 0.09, 0.16, 0.86)
		_draw_bevel_panel(rect, bg, border, 2.0 if sel else 1.1, sel)
		_canvas.draw_string(font, rect.position + Vector2(18.0, 23.0), items[i][0], HORIZONTAL_ALIGNMENT_LEFT, 290.0, 12.6, Color.WHITE if sel else Color(0.80, 0.86, 0.95))
		var badge_col: Color = items[i][2]
		var badge := Rect2(rect.end.x - 122.0, rect.position.y + 6.0, 108.0, 24.0)
		_canvas.draw_rect(badge, Color(badge_col.r * 0.16, badge_col.g * 0.16, badge_col.b * 0.20, 0.92))
		_canvas.draw_rect(badge, Color(badge_col.r, badge_col.g, badge_col.b, 0.75), false, 1.2)
		_canvas.draw_string(font, badge.position + Vector2(0.0, 16.5), items[i][1], HORIZONTAL_ALIGNMENT_CENTER, badge.size.x, 11.2, badge_col)


func _draw_keybind_menu(font: Font, panel: Rect2) -> void:
	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 42.0), "自定义键位设置  //  KEYBINDING", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 19.5, Color(1.0, 0.90, 0.38))
	var hint := "请按下新的键盘按键... (Esc 取消)" if not capturing_action.is_empty() else "点击或按 Enter 改键  ·  自动持久保存  ·  Esc 返回"
	var hint_col := Color(1.0, 0.88, 0.30) if not capturing_action.is_empty() else Color(0.72, 0.82, 0.94)
	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 68.0), hint, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 11.5, hint_col)

	var count := KeybindManager.REBINDABLE_ACTIONS.size()
	for i in range(_keybind_rects.size()):
		var rect: Rect2 = _keybind_rects[i]
		var sel := (selected_idx == i)
		var is_cap := false
		var left_txt := ""
		var right_txt := ""
		if i < count:
			var entry: Dictionary = KeybindManager.REBINDABLE_ACTIONS[i]
			var act := str(entry["action"])
			is_cap = (capturing_action == act)
			left_txt = str(entry["label"])
			right_txt = "等待按键..." if is_cap else "[ %s ]" % KeybindManager.get_action_key_label(act)
		elif i == count:
			left_txt = "恢复默认键位"
			right_txt = "重置默认"
		else:
			left_txt = "返回暂停菜单"
			right_txt = "Esc"

		var border := Color(0.35, 1.0, 0.72) if is_cap else (Color(1.0, 0.88, 0.34) if sel else Color(0.28, 0.38, 0.56, 0.65))
		var bg := Color(0.12, 0.18, 0.30, 0.96) if (sel or is_cap) else Color(0.06, 0.09, 0.16, 0.86)
		_draw_bevel_panel(rect, bg, border, 2.2 if (sel or is_cap) else 1.1, sel or is_cap)
		_canvas.draw_string(font, rect.position + Vector2(20.0, 25.0), left_txt, HORIZONTAL_ALIGNMENT_LEFT, 310.0, 12.8, Color.WHITE if (sel or is_cap) else Color(0.80, 0.86, 0.95))
		_canvas.draw_string(font, rect.position + Vector2(330.0, 25.0), right_txt, HORIZONTAL_ALIGNMENT_RIGHT, 170.0, 12.5, Color(0.38, 1.0, 0.74) if is_cap else Color(1.0, 0.88, 0.38))
