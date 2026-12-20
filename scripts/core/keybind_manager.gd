class_name KeybindManager
extends Object
## Manages rebindable primary keyboard actions in InputMap while preserving mouse/gamepad bindings.

const REBINDABLE_ACTIONS: Array[Dictionary] = [
	{"action": "move_left", "label": "向左移动", "default_key": KEY_A},
	{"action": "move_right", "label": "向右移动", "default_key": KEY_D},
	{"action": "jump", "label": "跳跃", "default_key": KEY_SPACE},
	{"action": "shoot", "label": "主武器射击", "default_key": KEY_J},
	{"action": "charge", "label": "充能冲锋", "default_key": KEY_SHIFT},
	{"action": "interrupt", "label": "打断踢", "default_key": KEY_L},
	{"action": "cast_spell", "label": "击晕波", "default_key": KEY_U},
]


static func get_default_bindings() -> Dictionary:
	var out: Dictionary = {}
	for entry: Dictionary in REBINDABLE_ACTIONS:
		out[str(entry["action"])] = int(entry["default_key"])
	return out


static func rebind_action_key(action_name: String, physical_keycode: Key) -> bool:
	if not InputMap.has_action(action_name) or physical_keycode == KEY_NONE or physical_keycode == KEY_ESCAPE:
		return false
	var existing := InputMap.action_get_events(action_name)
	var preserved: Array[InputEvent] = []
	var replaced := false
	for ev in existing:
		if ev is InputEventKey and not replaced:
			# Replace only the primary keyboard event; keep secondary keys (e.g. Arrows / K / Q) & mouse/gamepad intact
			var new_ev := InputEventKey.new()
			new_ev.physical_keycode = physical_keycode
			preserved.append(new_ev)
			replaced = true
		else:
			preserved.append(ev)
	if not replaced:
		var added := InputEventKey.new()
		added.physical_keycode = physical_keycode
		preserved.insert(0, added)

	InputMap.action_erase_events(action_name)
	for ev in preserved:
		InputMap.action_add_event(action_name, ev)
	return true


static func apply_saved_keybinds(bindings: Dictionary) -> void:
	if bindings.is_empty():
		return
	for entry: Dictionary in REBINDABLE_ACTIONS:
		var act := str(entry["action"])
		if bindings.has(act):
			var code := int(bindings[act])
			if code > 0:
				rebind_action_key(act, code as Key)


static func reset_defaults() -> Dictionary:
	var defaults := get_default_bindings()
	apply_saved_keybinds(defaults)
	return defaults


static func get_action_key_code(action_name: String) -> Key:
	if InputMap.has_action(action_name):
		for ev in InputMap.action_get_events(action_name):
			if ev is InputEventKey:
				var kev := ev as InputEventKey
				if kev.physical_keycode != KEY_NONE:
					return kev.physical_keycode
				if kev.keycode != KEY_NONE:
					return kev.keycode
	for entry: Dictionary in REBINDABLE_ACTIONS:
		if str(entry["action"]) == action_name:
			return int(entry["default_key"]) as Key
	return KEY_NONE


static func get_action_key_label(action_name: String) -> String:
	var code := get_action_key_code(action_name)
	if code == KEY_NONE:
		return "?"
	var raw := OS.get_keycode_string(code)
	if raw.is_empty():
		return str(code)
	return raw
