extends SceneTree
## Quick save (F2) and quick load (F4) have a key to themselves: pressing it (or L, which
## names a place) never also does something else. F5 to F12 stay free for the Godot editor.


func _initialize() -> void:
	InputMap.load_from_project_settings()
	var ok := _actions_on(KEY_F2) == [&"quick_save"] \
		and _actions_on(KEY_F4) == [&"quick_load"] \
		and _actions_on(KEY_L) == [&"name_place"]
	for key: Key in [KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10, KEY_F11, KEY_F12]:
		ok = ok and _actions_on(key).is_empty()
	print("PASS load key" if ok else "FAIL load key")
	quit(0 if ok else 1)


func _actions_on(key: Key) -> Array[StringName]:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	var found: Array[StringName] = []
	for action in InputMap.get_actions():
		if not String(action).begins_with("ui_") and event.is_action_pressed(action):
			found.append(action)
	return found
