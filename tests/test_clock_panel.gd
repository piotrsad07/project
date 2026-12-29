extends SceneTree
## The clock panel in the real Main scene: the time text, the pause and speed buttons (the active
## one is pressed in), the keys, and that pausing really stops the simulation. No window needed.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_clock_panel.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var panel: ClockPanel = main.get_node("UI/ClockPanel")
	_check(_label_texts(panel).has(state.clock.describe_with_season()), "the panel shows the season and time at the start (%s)" % state.clock.describe_with_season())
	_check(_label_texts(panel).any(func(t: String) -> bool: return t.contains("Day 1, 06:00")), "the start text has Day 1, 06:00")
	var speed_buttons := _speed_buttons(panel)
	_check(speed_buttons.size() == 6, "there is a button for half speed and each of 1x to 5x")
	_check(speed_buttons[1].button_pressed and not speed_buttons[0].button_pressed, "1x is the active one")

	speed_buttons[4].pressed.emit()
	_check(state.clock.speed == 4, "the 4x button sets speed 4")
	_check(speed_buttons[4].button_pressed and not speed_buttons[1].button_pressed, "and 4x is now the active one")

	_check(panel.ribbon_text() == state.clock.describe_with_season() and not panel.is_ribbon_paused(), "the ribbon shows the season and time, green")
	var pause_button := _find_button(panel, "II")
	pause_button.pressed.emit()
	_check(state.clock.paused and pause_button.button_pressed, "the Pause button pauses and shows it")
	_check(panel.ribbon_text() == "Paused" and panel.is_ribbon_paused(), "pausing shows Paused on a red ribbon")
	_check(_speed_buttons(panel).all(func(b: Button) -> bool: return b.visible and not b.disabled), "the speed buttons stay while paused")
	pause_button.pressed.emit()
	_check(not state.clock.paused and panel.ribbon_text() == state.clock.describe_with_season() and not panel.is_ribbon_paused(), "unpausing restores the ribbon")
	pause_button.pressed.emit()

	# The sundial.
	_check(is_equal_approx(ClockPanel.sun_angle(6.0, 6.0, 20.0), PI), "sun at sunrise: PI")
	_check(is_equal_approx(ClockPanel.sun_angle(13.0, 6.0, 20.0), PI / 2.0), "sun at the midpoint: PI / 2")
	_check(is_equal_approx(ClockPanel.sun_angle(20.0, 6.0, 20.0), 0.0), "sun at sunset: 0")
	_check(is_equal_approx(ClockPanel.sun_angle(2.0, 6.0, 20.0), PI) and is_equal_approx(ClockPanel.sun_angle(23.0, 6.0, 20.0), 0.0), "the angle clamps at night")
	var defaults := GameClockDef.new()
	_check(defaults.sunrise_hour == 6.0 and defaults.sunset_hour == 20.0, "GameClockDef defaults are 6 and 20")
	var shipped: GameClockDef = load("res://data/game_clock.tres")
	_check(shipped.sunrise_hour == 6.0 and shipped.sunset_hour == 20.0, "game_clock.tres has 6 and 20")
	var sun_at_start := panel.sun_position()
	state.clock.total_hours = 13.0
	panel.refresh_time()
	_check(panel.sun_position().x > sun_at_start.x and panel.sun_position().y < sun_at_start.y, "the sun moves up and right from 06:00 to 13:00")
	state.clock.total_hours = 6.0

	state.clock.advance(5.0)
	state.clock.set_paused(false)
	state.clock.advance(5.0)
	panel.refresh_time()
	_check(_label_texts(panel).has(state.clock.describe_with_season()), "the text follows the clock (%s)" % state.clock.describe_with_season())

	# Keys.
	for action in ["game_pause", "game_speed_up", "game_speed_down"]:
		_check(InputMap.has_action(action), "the %s action exists" % action)
	_check(_key_is(KEY_SPACE, "game_pause"), "Space is pause")
	_check(_key_is(KEY_EQUAL, "game_speed_up") and _key_is(KEY_KP_ADD, "game_speed_up"), "= and numpad + speed up")
	_check(_key_is(KEY_MINUS, "game_speed_down") and _key_is(KEY_KP_SUBTRACT, "game_speed_down"), "- and numpad - slow down")
	state.clock.set_speed(1)
	_press(main, "game_speed_up")
	_check(state.clock.speed == 2, "the speed up key goes from 1x to 2x")
	_press(main, "game_speed_down")
	_press(main, "game_speed_down")
	_check(state.clock.speed == 0.5, "the slow down key goes on to half speed and stops there")
	var digit_keys: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
	for step in range(1, 6):
		var action := "game_speed_%d" % int(step)
		_check(InputMap.has_action(action) and _key_is(digit_keys[step - 1], action), "key %d is %s" % [step, action])
	_press(main, "game_speed_3")
	_check(state.clock.speed == 3, "key 3 jumps straight to 3x")
	_press(main, "game_speed_5")
	_check(state.clock.speed == 5, "key 5 jumps straight to 5x")
	_press(main, "game_speed_1")
	_check(state.clock.speed == 1, "key 1 goes back to 1x")
	_press(main, "game_pause")
	_check(state.clock.paused, "the Space key pauses")
	_press(main, "game_pause")
	_check(not state.clock.paused, "and resumes")

	# Pausing stops the simulation in Main's own loop.
	var worker: Worker = main.worker_system.workers[0]
	var type: BuildingDef = load("res://data/buildings/storehouse.tres")
	var spot: Vector2i = state.find_building_spot(type, worker.tile + Vector2i(8, 0))
	var store := state.add_building(type, spot)
	WorkerWalk.plan_route_to(worker, store, main.pathfinding)
	state.clock.set_paused(true)
	var before := worker.walker.position
	main._process(0.5)
	_check(worker.walker.position == before, "paused: a worker does not move")
	state.clock.set_paused(false)
	main._process(0.5)
	_check(worker.walker.position != before, "running: the same worker walks")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _key_is(keycode: Key, action: String) -> bool:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	return key.is_action_pressed(action)


func _press(main: Node, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	main._unhandled_input(event)


## The speed buttons are the ones named like "3x".
func _speed_buttons(panel: Node) -> Array[Button]:
	var found: Array[Button] = []
	for node in _all_nodes(panel):
		if node is Button and (node as Button).text.ends_with("x"):
			found.append(node)
	return found


func _find_button(panel: Node, text: String) -> Button:
	for node in _all_nodes(panel):
		if node is Button and (node as Button).text == text:
			return node
	return null


func _label_texts(panel: Node) -> Array[String]:
	var texts: Array[String] = []
	for node in _all_nodes(panel):
		if node is Label:
			texts.append((node as Label).text)
	return texts


func _all_nodes(node: Node) -> Array[Node]:
	var result: Array[Node] = [node]
	for child in node.get_children():
		result.append_array(_all_nodes(child))
	return result


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
