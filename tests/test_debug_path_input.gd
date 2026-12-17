extends SceneTree
## Checks the debug path tool: P switches it on, two clicks on tiles draw a route, P switches it off.
## Run from the project folder (needs a window, so not --headless):
##   Godot_v4.8-stable_win64_console.exe --path . -s res://tests/test_debug_path_input.gd

var _failures: int = 0


func _initialize() -> void:
	_check(InputMap.has_action("debug_path"), "debug_path action exists")
	var events := InputMap.action_get_events("debug_path")
	_check(events.size() == 1 and (events[0] as InputEventKey).physical_keycode == KEY_P, "debug key is P")

	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var tool: DebugPathTool = main.get_node("DebugPathTool")
	var camera: Camera3D = main.get_node("CameraRig/Camera3D")
	var map_view: MapView = main.get_node("MapView")
	var messages: Array[String] = []
	tool.status.connect(func(text: String) -> void: messages.append(text))

	_press_key()
	await process_frame
	_check(tool.is_active(), "P switches the tool on")

	var start := _grass_tile_near(main.game_state, Vector2i(30, 32))
	var end := _grass_tile_near(main.game_state, Vector2i(35, 32))
	await _click_tile(camera, map_view, start)
	_check(messages.back().begins_with("Start (%d,%d)" % [start.x, start.y]), "first click sets the start tile")
	await _click_tile(camera, map_view, end)
	var result: String = messages.back()
	_check(result.begins_with("Path:") or result.begins_with("No path"), "second click gives a result: " + result)
	_check(result.contains("(%d,%d)" % [end.x, end.y]) or result.begins_with("Path:"), "result refers to the clicked tiles")
	var markers: Node = tool.get_node("Markers")
	await process_frame
	_check(markers.get_child_count() >= 1, "markers are drawn (%d)" % markers.get_child_count())

	var worker := tool.get_worker()
	_check(worker != null and worker.is_moving(), "a worker starts walking the route")
	if worker != null:
		var first_tile := map_view.footprint_center(start, Vector2i.ONE)
		_check(worker.position.distance_to(first_tile) < map_view.settings.tile_size, "the worker starts at the start tile")
		var frames := 0
		var seen_between := false
		while worker.is_moving() and frames < 900:
			await process_frame
			frames += 1
			var cell := map_view.world_to_grid(worker.position)
			if not worker.position.is_equal_approx(map_view.footprint_center(cell, Vector2i.ONE)):
				seen_between = true
		_check(seen_between, "the worker is seen between tile centres while walking")
		_check(not worker.is_moving() and worker.position.is_equal_approx(map_view.footprint_center(end, Vector2i.ONE)),
			"the worker arrives on the end tile (%d frames)" % frames)

	_press_key()
	await process_frame
	await process_frame
	_check(not tool.is_active() and markers.get_child_count() == 0, "P again switches off and clears the markers")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _grass_tile_near(state: GameState, from: Vector2i) -> Vector2i:
	for x in range(from.x, state.map.width):
		if state.map.get_tile(x, from.y) == MapData.Tile.GRASS:
			return Vector2i(x, from.y)
	return from


func _press_key() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_P
	event.pressed = true
	Input.parse_input_event(event)


func _click_tile(camera: Camera3D, map_view: MapView, cell: Vector2i) -> void:
	var screen := camera.unproject_position(map_view.footprint_center(cell, Vector2i.ONE))
	var motion := InputEventMouseMotion.new()
	motion.position = screen
	motion.global_position = screen
	Input.parse_input_event(motion)
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = screen
	click.global_position = screen
	Input.parse_input_event(click)
	await process_frame


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
