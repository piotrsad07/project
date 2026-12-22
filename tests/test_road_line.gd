extends SceneTree
## Checks L-shaped road dragging: the tiles (RoadLine), the command and the placer.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_road_line.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	_test_shape()
	_test_command_skips_blocked()
	_test_command_all_or_nothing()
	_check(InputMap.has_action("road_draw"), "the road_draw action exists")
	_check(InputMap.has_action("road_cancel"), "the road_cancel action exists")
	await _test_placer()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_shape() -> void:
	var line := RoadLine.cells(Vector2i(1, 1), Vector2i(3, 3), true)
	_check(line == [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 2), Vector2i(3, 3)], "x first bends at the far x")
	line = RoadLine.cells(Vector2i(3, 3), Vector2i(1, 1), false)
	_check(line == [Vector2i(3, 3), Vector2i(3, 2), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 1)], "y first, going backwards")
	_check(RoadLine.cells(Vector2i(2, 2), Vector2i(2, 2), true).size() == 1, "a click is one tile")
	_check(RoadLine.cells(Vector2i(0, 0), Vector2i(3, 0), false).size() == 4, "a straight line has no doubled tile")


func _test_command_skips_blocked() -> void:
	var state := _make_state(10)
	var line := RoadLine.cells(Vector2i(0, 2), Vector2i(4, 2), true)
	_check(state.execute(PlaceRoadLineCommand.new(_road, line)), "a line over a tree is laid")
	_check(state.road_at(Vector2i(2, 2)) == null and state.road_at(Vector2i(4, 2)) == _road, "the tree tile is skipped")
	_check(state.stockpile.total(_wood) == 6, "only the 4 laid tiles are paid for")
	_check(not state.execute(PlaceRoadLineCommand.new(_road, line)), "nothing left to lay is refused")


func _test_command_all_or_nothing() -> void:
	var state := _make_state(3)
	var line := RoadLine.cells(Vector2i(0, 0), Vector2i(3, 0), true)
	_check(not state.execute(PlaceRoadLineCommand.new(_road, line)), "4 tiles with 3 wood is refused")
	_check(state.road_at(Vector2i(0, 0)) == null and state.stockpile.total(_wood) == 3, "nothing is laid or paid")


func _test_placer() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var placer: RoadPlacer = main.get_node("RoadPlacer")
	var state: GameState = main.game_state
	var start := _free_corner(state)
	_check(start != Vector2i(-1, -1), "the map has a free square to draw on")
	var before := state.stockpile.total(_wood)
	placer.start_placing(_road)
	placer.begin_drag(start)
	placer.drag_to(start + Vector2i(0, 1))
	placer.drag_to(start + Vector2i(2, 2))
	var label: Label = placer.find_child("RoadCostLabel", true, false)
	_check(label.visible and label.text == "5 tiles: %s" % StockpileService.describe(RoadLine.total_cost(_road, 5)), "the total cost is shown: " + label.text)
	_check(state.road_at(start) == null, "nothing is built while dragging")
	placer.finish_drag()
	_check(state.road_at(start + Vector2i(0, 2)) == _road and state.road_at(start + Vector2i(1, 0)) == null, "the first drag direction sets the bend")
	_check(state.stockpile.total(_wood) == before - 5 and placer.is_placing() and not label.visible, "paid once, still in road mode")
	placer.begin_drag(start + Vector2i(2, 0))
	var cancel := InputEventAction.new()
	cancel.action = &"road_cancel"
	cancel.pressed = true
	placer._unhandled_input(cancel)
	_check(placer.is_placing() and state.stockpile.total(_wood) == before - 5, "cancel drops the drag and stays in road mode")
	placer._unhandled_input(cancel)
	_check(not placer.is_placing(), "a second cancel leaves road mode")
	main.queue_free()


## The corner of a 3x3 square where every tile can take a road.
func _free_corner(state: GameState) -> Vector2i:
	for x in state.map.width - 3:
		for y in state.map.height - 3:
			if _is_free_square(state, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _is_free_square(state: GameState, corner: Vector2i) -> bool:
	for x in 3:
		for y in 3:
			if not state.is_tile_buildable(corner + Vector2i(x, y)):
				return false
	return true


## A small all-grass map with a tree at (2,2).
func _make_state(wood: int) -> GameState:
	var map := MapData.new(10, 10)
	map.set_tile(2, 2, MapData.Tile.TREE)
	return StateFactory.with_goods(map, {_wood: wood})


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		_failures += 1
		print("FAIL: " + label)
