extends SceneTree
## Checks that the debug path line is only drawn for routes of 2 or more points, and that
## an old line is always cleared (a one-vertex line makes Godot log an error every frame).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_debug_path_lines.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var tool: DebugPathTool = main.get_node("DebugPathTool")
	var state: GameState = main.game_state
	var spot := _find_grass_area(state.map, 8, 3)
	_check(spot != Vector2i(-1, -1), "found a grass area for the test")

	# A route of 0 points: no path (the target is off the map), so no line.
	tool.show_path(spot, Vector2i(-5, -5))
	await process_frame
	_check(_line_count(tool) == 0, "a route of 0 points draws no line")
	_check(tool.get_worker() == null, "and sends no worker")

	# A route of 1 point: the same tile twice.
	tool.show_path(spot, spot)
	await process_frame
	_check(_line_count(tool) == 0, "a route of 1 point draws no line")
	_check(tool.get_worker() == null, "and sends no worker")

	# A route of 2 or more points draws a line with that many vertices.
	tool.show_path(spot, spot + Vector2i(6, 0))
	await process_frame
	var lines := _lines(tool)
	_check(lines.size() == 1, "a longer route draws exactly one line")
	if lines.size() == 1:
		var mesh := lines[0].mesh as ImmediateMesh
		_check(mesh.get_surface_count() == 1, "the line has its surface")
	_check(tool.last_smoothed.size() >= 2 and tool.get_worker() != null, "and a worker walks it")

	# An old line is cleared by a following short route.
	tool.show_path(spot, spot)
	await process_frame
	_check(_line_count(tool) == 0, "a 1-point route after a long one clears the old line")
	tool.show_path(spot, spot + Vector2i(6, 0))
	await process_frame
	tool.show_path(spot, Vector2i(-5, -5))
	await process_frame
	_check(_line_count(tool) == 0, "a 0-point route after a long one clears the old line")

	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _lines(tool: DebugPathTool) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child in tool.get_node("Markers").get_children():
		if child.name.begins_with("SmoothedLine") and not child.is_queued_for_deletion():
			result.append(child as MeshInstance3D)
	return result


func _line_count(tool: DebugPathTool) -> int:
	return _lines(tool).size()


func _find_grass_area(map: MapData, width: int, height: int) -> Vector2i:
	for y in range(0, map.height - height):
		for x in range(0, map.width - width):
			var clear := true
			for dy in height:
				for dx in width:
					if map.get_tile(x + dx, y + dy) != MapData.Tile.GRASS:
						clear = false
			if clear:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
