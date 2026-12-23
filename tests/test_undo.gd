extends SceneTree
## Undo of the last placement (UndoPlacementCommand), its button, and the preview patterns.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_undo.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _farm: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")


func _initialize() -> void:
	_test_building()
	_test_finished_building()
	_test_road()
	_test_fields()
	_test_move()
	await _test_in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## An empty grass map with a warehouse holding plenty of everything the tests spend.
func _state() -> GameState:
	var goods: Dictionary[ResourceDef, int] = {}
	for cost: Dictionary[ResourceDef, int] in [_house.cost, _farm.cost, _road.cost]:
		for resource in cost:
			goods[resource] = 100
	var state := StateFactory.with_goods(MapData.new(40, 30), goods)
	state.rules = GameRulesDef.new()
	return state


func _totals(state: GameState) -> Array[int]:
	var result: Array[int] = []
	for resource in _house.cost:
		result.append(state.stockpile.total(resource))
	return result


func _test_building() -> void:
	var state := _state()
	var undo := UndoPlacementCommand.new()
	_check(not state.execute(undo), "nothing to undo at the start")
	var before := _totals(state)
	var first := PlaceBuildingCommand.new(_house, Vector2i(5, 5))
	var second := PlaceBuildingCommand.new(_house, Vector2i(12, 5))
	_check(state.execute(first) and state.execute(second), "two houses placed")
	_check(state.execute(undo), "undo is allowed")
	_check(not state.buildings.has(second.site) and state.buildings.has(first.site), "only the last one goes")
	_check(not state.execute(undo), "one step only")
	state.execute(DemolishBuildingCommand.new(first.site.grid_position))
	_check(_totals(state) == before, "everything is refunded")

	var plan := PlaceBuildingCommand.new(_house, Vector2i(12, 5), 0, true)
	state.execute(plan)
	_check(state.execute(undo) and not state.buildings.has(plan.site), "a plan can be undone")


func _test_finished_building() -> void:
	var state := _state()
	var command := PlaceBuildingCommand.new(_house, Vector2i(5, 5))
	state.execute(command)
	state.finish_construction(command.site)
	_check(not state.execute(UndoPlacementCommand.new()), "a finished building can't be undone")
	_check(state.buildings.has(command.site), "and stays")


func _test_road() -> void:
	var state := _state()
	var resource: ResourceDef = _road.cost.keys()[0] if not _road.cost.is_empty() else null
	var before := state.stockpile.total(resource) if resource != null else 0
	var line: Array[Vector2i] = [Vector2i(5, 10), Vector2i(6, 10), Vector2i(7, 10)]
	state.execute(PlaceRoadLineCommand.new(_road, line))
	_check(state.execute(UndoPlacementCommand.new()), "a road drag can be undone")
	_check(line.all(func(cell: Vector2i) -> bool: return state.road_at(cell) == null), "all its tiles go")
	_check(resource == null or state.stockpile.total(resource) == before, "and are paid back in full")

	state.execute(PlaceRoadLineCommand.new(_road, line))
	state.execute(RemoveRoadCommand.new(line[0]))
	var after_removal := state.stockpile.total(resource) if resource != null else 0
	state.execute(UndoPlacementCommand.new())
	_check(resource == null or state.stockpile.total(resource) == after_removal + _road.cost[resource] * 2,
			"a tile already removed is not paid back twice")


func _test_fields() -> void:
	var state := _state()
	var farm := state.add_building(_farm, Vector2i(10, 10))
	var add := PlaceFieldCommand.new(farm, Rect2i(13, 10, 2, 2))
	_check(state.execute(add), "fields added")
	_check(state.execute(UndoPlacementCommand.new()), "a field drag can be undone")
	_check(state.fields.cells_of(farm).is_empty(), "the fields are gone")


func _test_move() -> void:
	var state := _state()
	var house := state.add_building(_house, Vector2i(5, 5))
	var move := MoveBuildingCommand.new(house.grid_position, Vector2i(15, 5))
	_check(state.execute(move), "move ordered")
	_check(state.execute(UndoPlacementCommand.new()), "a move order can be undone")
	_check(house.move_site == null and house.grid_position == Vector2i(5, 5), "the house stays where it was")


func _test_in_main() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Z
	key.ctrl_pressed = true
	key.pressed = true
	_check(key.is_action_pressed("undo_placement", false, true), "Ctrl+Z is undo")
	_check(not key.is_action_pressed("plan_mode", false, true), "and not planning mode")

	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var button: UndoButton = main.undo_button
	button.set_process(false)
	_check(not button.visible, "no button before anything is placed")
	var centre := Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0))
	var spot: Vector2i = state.find_building_spot(_house, centre)
	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	placer.set_process(false)
	placer.planning = true   # a plan needs no materials
	placer.start_placing(_house)
	placer.preview_at(spot)
	_check(placer.preview_pattern() == PreviewStyle.Pattern.DOTS, "a plan preview is dotted")
	placer.planning = false
	placer.preview_at(Vector2i(-20, -20))
	_check(placer.preview_pattern() == PreviewStyle.Pattern.STRIPES, "a blocked preview is striped")
	placer.planning = true
	placer.place_at(spot)
	_check(button.visible and button.text.contains("Ctrl+Z"), "placing shows the button")
	button._process(state.rules.undo_seconds - 0.5)
	_check(button.visible, "it stays for the time in the rules")
	button._process(1.0)
	_check(not button.visible and not button.undo() and state.site_at(spot) != null, "then the offer ends")

	spot = state.find_building_spot(_house, centre)
	state.execute(PlaceBuildingCommand.new(_house, spot, 0, true))
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	_check(state.building_at(spot) == null, "Ctrl+Z takes the plan back")
	_check(not button.visible, "and the button goes")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
