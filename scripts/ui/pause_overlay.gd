class_name PauseOverlay
extends CanvasLayer
## High-contrast in-combat Pause & Accessibility Settings Menu (Esc).

signal resume_requested()
signal restart_requested()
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

	for i in range(11):
		_item_rects.append(Rect2(410.0, 128.0 + float(i) * 43.0, 460.0, 36.0))
	for i in range(KeybindManager.REBINDABLE_ACTIONS.size() + 2):
		_keybind_rects.append(Rect2(390.0, 148.0 + float(i) * 48.0, 500.0, 40.0))


func open_menu() -> void:
	if is_open:
		return
	is_open = true
	in_keybind_menu = false
	capturing_action = ""
	selected_idx = 0
	visible = true
	get_tree().paused = true
	_canvas.queue_redraw()


func close_menu() -> void:
	if not is_open:
		return
	is_open = false
	in_keybind_menu = false
	capturing_action = ""
	visible = false
	get_tree().paused = false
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
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.physical_keycode == KEY_ESCAPE:
			if in_keybind_menu:
				in_keybind_menu = false
				selected_idx = 0
				_canvas.queue_redraw()
			else:
				close_menu()
				resume_requested.emit()
			get_viewport().set_input_as_handled()
		elif kev.physical_keycode == KEY_UP or kev.physical_keycode == KEY_W:
			selected_idx = posmod(selected_idx - 1, active_rects.size())
			_canvas.queue_redraw()
			get_viewport().set_input_as_handled()
		elif kev.physical_keycode == KEY_DOWN or kev.physical_keycode == KEY_S:
			selected_idx = posmod(selected_idx + 1, active_rects.size())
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
	match idx:
		0:
			close_menu()
			resume_requested.emit()
		1:
			close_menu()
			restart_requested.emit()
		2:
			difficulty_cycled.emit()
			_canvas.queue_redraw()
		3:
			talent_cycled.emit()
			_canvas.queue_redraw()
		4:
			aim_toggled.emit()
			_canvas.queue_redraw()
		5:
			shake_toggled.emit()
			_canvas.queue_redraw()
		6:
			colorblind_toggled.emit()
			_canvas.queue_redraw()
		7:
			sfx_toggled.emit()
			_canvas.queue_redraw()
		8:
			bgm_toggled.emit()
			_canvas.queue_redraw()
		9:
			in_keybind_menu = true
			selected_idx = 0
			_canvas.queue_redraw()
		10:
			close_menu()
			return_to_lobby_requested.emit()


func _activate_keybind_item(idx: int) -> void:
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
		selected_idx = 9
		_canvas.queue_redraw()


func _on_draw() -> void:
	if not is_open:
		return
	var font := ThemeDB.fallback_font
	if font == null:
		return

	_canvas.draw_rect(Rect2(0.0, 0.0, 1280.0, 720.0), Color(0.02, 0.03, 0.06, 0.74))
	var panel := Rect2(360.0, 56.0, 560.0, 596.0)
	_canvas.draw_rect(panel, Color(0.06, 0.08, 0.14, 0.96))
	_canvas.draw_rect(panel, Color(0.32, 0.86, 1.0), false, 2.5)

	if in_keybind_menu:
		_draw_keybind_menu(font, panel)
		return

	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 34.0), "暂停与设置  //  PAUSED & SETTINGS", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 19, Color(1.0, 0.88, 0.32))
	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 54.0), "上下键 / 鼠标选择 · Enter 切换 · Esc 继续", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 11.0, Color(0.7, 0.78, 0.9))

	var diff := CombatStats.get_difficulty_profile()
	var talent := CombatStats.get_talent_profile()
	var free_aim := bool(SaveManager.get_setting("free_mouse_aim", false))
	var labels: Array[String] = [
		"继续战斗  (Esc)",
		"重新开始当前试炼  (R)",
		"难度：[%s]  (切换并重开)" % str(diff["name"]),
		"流派：[%s]" % str(talent["name"]),
		"瞄准模式：[%s]  (F)" % ("360° 鼠标" if free_aim else "8向 跑轰"),
		"屏幕震动：[%s]" % ("开启" if SaveManager.is_screen_shake_enabled() else "关闭"),
		"色盲高对比读条：[%s]" % ("开启 (蓝/橙/品红)" if SaveManager.is_colorblind_palette() else "关闭 (默认)"),
		"音效 SFX：[%s]" % ("静音" if SfxSynth.muted else "开启"),
		"音乐 BGM：[%s]  (M)" % ("静音" if BgmSynth.muted else "开启"),
		"自定义键位设置 (键鼠改键)",
		"返回试炼大厅",
	]

	for i in range(labels.size()):
		var rect: Rect2 = _item_rects[i]
		var sel := (selected_idx == i)
		var border := Color(1.0, 0.86, 0.32) if sel else Color(0.28, 0.38, 0.54, 0.8)
		_canvas.draw_rect(rect, Color(0.14, 0.2, 0.32, 0.95) if sel else Color(0.08, 0.11, 0.18, 0.9))
		_canvas.draw_rect(rect, border, false, 2.2 if sel else 1.2)
		_canvas.draw_string(font, rect.position + Vector2(0.0, 23.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12.8, Color.WHITE if sel else Color(0.78, 0.84, 0.94))


func _draw_keybind_menu(font: Font, panel: Rect2) -> void:
	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 38.0), "自定义键位设置  //  KEYBINDING", HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 19, Color(1.0, 0.88, 0.32))
	var hint := "请按下新的键盘按键... (Esc 取消)" if not capturing_action.is_empty() else "点击或按 Enter 改键 · 自动持久保存 · Esc 返回"
	var hint_col := Color(1.0, 0.86, 0.28) if not capturing_action.is_empty() else Color(0.7, 0.78, 0.9)
	_canvas.draw_string(font, Vector2(panel.position.x, panel.position.y + 62.0), hint, HORIZONTAL_ALIGNMENT_CENTER, panel.size.x, 11.5, hint_col)

	var count := KeybindManager.REBINDABLE_ACTIONS.size()
	for i in range(_keybind_rects.size()):
		var rect: Rect2 = _keybind_rects[i]
		var sel := (selected_idx == i)
		var is_cap := false
		var text := ""
		if i < count:
			var entry: Dictionary = KeybindManager.REBINDABLE_ACTIONS[i]
			var act := str(entry["action"])
			is_cap = (capturing_action == act)
			var key_str := "等待按键..." if is_cap else "[ %s ]" % KeybindManager.get_action_key_label(act)
			text = "%s    →    %s" % [str(entry["label"]), key_str]
		elif i == count:
			text = "恢复默认键位 (A / D / Space / J / Shift / L / U)"
		else:
			text = "返回暂停菜单"

		var border := Color(0.35, 1.0, 0.72) if is_cap else (Color(1.0, 0.86, 0.32) if sel else Color(0.28, 0.38, 0.54, 0.8))
		_canvas.draw_rect(rect, Color(0.18, 0.24, 0.36, 0.96) if (sel or is_cap) else Color(0.08, 0.11, 0.18, 0.9))
		_canvas.draw_rect(rect, border, false, 2.4 if (sel or is_cap) else 1.2)
		_canvas.draw_string(font, rect.position + Vector2(0.0, 25.5), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 13.0, Color(1.0, 0.94, 0.42) if is_cap else (Color.WHITE if sel else Color(0.78, 0.84, 0.94)))
