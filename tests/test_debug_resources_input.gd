extends SceneTree
## Checks that the debug key (B, action debug_add_resources) adds resources once per press.
## Run from the project folder (needs a window, so not --headless):
##   Godot_v4.8-stable_win64_console.exe --path . -s res://tests/test_debug_resources_input.gd

var _failures: int = 0


func _initialize() -> void:
	_check(InputMap.has_action("debug_add_resources"), "debug_add_resources action exists")
	var events := InputMap.action_get_events("debug_add_resources")
	_check(events.size() == 1 and (events[0] as InputEventKey).physical_keycode == KEY_B, "debug key is B")

	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var state: GameState = main.game_state
	var calls: Array[int] = [0]
	state.stock.changed.connect(func() -> void: calls[0] += 1)
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var start_wood := state.stock.get_amount(wood)

	_send_key(true, false)
	await process_frame
	_check(calls[0] == 1 and state.stock.get_amount(wood) == start_wood + 100,
		"one press adds 100 once")

	for i in 30:  # key held down: the OS sends repeat (echo) events
		_send_key(true, true)
		await process_frame
	_send_key(false, false)
	await process_frame
	_check(calls[0] == 1, "holding the key does not add again")

	_send_key(true, false)
	await process_frame
	_check(calls[0] == 2, "a second press adds again")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _send_key(pressed: bool, echo: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_B
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
