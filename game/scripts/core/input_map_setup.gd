class_name InputMapSetup
extends RefCounted

## Idempotently ensures all keyboard and mouse input actions exist at runtime.

static func ensure_actions() -> void:
	_bind_keys("move_forward", [KEY_W, KEY_UP])
	_bind_keys("move_back", [KEY_S, KEY_DOWN])
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("jump", [KEY_SPACE])
	_bind_keys("interact", [KEY_E])
	_bind_keys("pause", [KEY_ESCAPE])
	_bind_keys("choice_1", [KEY_1, KEY_KP_1])
	_bind_keys("choice_2", [KEY_2, KEY_KP_2])
	_bind_keys("choice_3", [KEY_3, KEY_KP_3])
	_bind_keys("use_hint", [KEY_H])
	_bind_keys("cam_left", [KEY_Q])
	_bind_keys("cam_right", [KEY_E])
	_bind_keys("attack", [KEY_J])
	_bind_mouse_button("attack", MOUSE_BUTTON_LEFT)


static func _bind_keys(action: StringName, keycodes: Array[Key]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for code: Key in keycodes:
		var already_bound: bool = false
		for existing: InputEvent in InputMap.action_get_events(action):
			if existing is InputEventKey and (existing as InputEventKey).physical_keycode == code:
				already_bound = true
				break
		if not already_bound:
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = code
			ev.keycode = code
			InputMap.action_add_event(action, ev)


static func _bind_mouse_button(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for existing: InputEvent in InputMap.action_get_events(action):
		if existing is InputEventMouseButton and (existing as InputEventMouseButton).button_index == button:
			return
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)
