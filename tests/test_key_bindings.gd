extends SceneTree
## Changing keys: swapping, refusing fixed keys, remembering, hints and the Keys page.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_key_bindings.gd

const PATH := "user://test_keys.cfg"

var _failures: int = 0


func _initialize() -> void:
	DirAccess.remove_absolute(PATH)
	var codes: Dictionary[int, StringName] = {}
	for action in KeyBindings.names():
		var code := KeyBindings.key_of(action)
		_check_quiet(code != 0, "%s has a key" % action)
		_check_quiet(not codes.has(code), "%s shares its key with %s" % [action, codes.get(code, &"")])
		codes[code] = action
	_check(KeyBindings.label(&"camera_turn_left") == ",", "a comma reads as ,")
	_check(KeyBindings.label(&"undo_placement") == "Ctrl+Z", "modifiers are named")
	var jobs := KeyBindings.key_of(&"toggle_jobs")
	var trade := KeyBindings.key_of(&"toggle_trade")
	_check(KeyBindings.assign(&"toggle_jobs", trade, PATH), "a taken key can be picked")
	_check(KeyBindings.key_of(&"toggle_jobs") == trade and KeyBindings.key_of(&"toggle_trade") == jobs,
			"the two swap")
	_check(not KeyBindings.assign(&"toggle_jobs", KEY_ESCAPE, PATH), "Esc is refused")
	_check(KeyBindings.fill("{toggle_jobs} opens") == "T opens", "hints name the new key")
	InputMap.load_from_project_settings()
	KeyBindings.apply_saved(PATH)
	_check(KeyBindings.key_of(&"toggle_jobs") == trade, "the change is remembered")

	var page := KeysPage.new(PATH)
	root.add_child(page)
	await process_frame
	page.wait_for(&"game_pause")
	var press := InputEventKey.new()
	press.physical_keycode = KEY_F9
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	await process_frame
	_check(page.button(&"game_pause").text == "F9", "pressing a key changes it")
	page.reset_keys()
	_check(KeyBindings.key_of(&"toggle_jobs") == jobs and KeyBindings.key_of(&"game_pause") == KEY_SPACE,
			"the usual keys come back")
	page.free()

	DirAccess.remove_absolute(PATH)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check_quiet(condition: bool, message: String) -> void:
	if not condition:
		_check(false, message)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
