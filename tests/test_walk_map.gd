extends SceneTree
## The walking map: walk costs from the storehouses, the colouring, its key, the key press and
## the build menu button.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_walk_map.gd

var _failures: int = 0
var _requests: int = 0


func _initialize() -> void:
	_test_costs()
	await _test_in_main()
	print("test_walk_map: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## On a small map the costs equal the ones of the game's own route search.
func _test_costs() -> void:
	var state := GameState.new(MapData.new(20, 12))
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var road: RoadDef = (load("res://data/road_catalog.tres") as RoadCatalog).roads[0]
	var house: BuildingDef = load("res://data/buildings/house.tres")
	for y in 10:
		state.add_building(house, Vector2i(8, y))
	for x in range(0, 8):
		state.execute(PlaceRoadCommand.new(road, Vector2i(x, 2)))
	var area := state.map.rect()
	var starts: Array[Vector2i] = [Vector2i(1, 2), Vector2i(18, 11)]
	var costs := WalkTimeMap.compute(service, area, starts)
	var wrong := 0
	var walkable := 0
	for y in area.size.y:
		for x in area.size.x:
			var cell := area.position + Vector2i(x, y)
			if not service.is_walkable(cell):
				wrong += 1 if costs.has(cell) else 0
				continue
			walkable += 1
			var best := INF
			for start in starts:
				var path := service.find_path(start, cell)
				if not path.is_empty():
					best = minf(best, service.path_cost(path))
			if not is_equal_approx(costs.get(cell, INF), best):
				wrong += 1
	_check(wrong == 0, "costs match the route search (%d tiles differ)" % wrong)
	_check(costs.size() == walkable, "every reachable tile has a cost")
	var none: Array[Vector2i] = []
	_check(WalkTimeMap.compute(service, area, none).is_empty(), "no start, no costs")


func _test_in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var overlay: MapOverlayView = main.map_overlay
	var view: WalkMapView = main.walk_map
	view.set_process(false)

	for store in state.stockpile.warehouses():
		state.execute(DemolishBuildingCommand.new(store.grid_position))
	if state.stockpile.warehouses().is_empty():
		view.toggle()
		_check(view.is_showing() and overlay.shown_cells().is_empty(), "no storehouse: no tiles")
		_check(overlay.key_texts() == PackedStringArray(["No storehouse yet"]), "and the key says why")
		view.toggle()
		_check(not view.is_showing(), "toggle closes it")

	var store := _add_store(state, main.pathfinding)
	_check(store != null, "a storehouse stands")
	_press(false)
	_check(view.is_showing(), "the walk_map key shows it")
	_check(overlay.key_texts() == PackedStringArray(["under half an hour", "under 1 hour", "under 2 hours", "longer"]),
			"with the four bands: %s" % [overlay.key_texts()])
	var def: WalkMapDef = load("res://data/walk_map.tres")
	var door := store.entrance_cell()
	_check(overlay.shown_cells().get(door) == def.band_colors[0], "the door is in the first band")
	_check(def.band_of(0.4) == 0 and def.band_of(0.5) == 1 and def.band_of(1.5) == 2 and def.band_of(9.0) == 3,
			"bands by game hours")

	var shown := overlay.shown_cells().size()
	view._process(0.5)
	state.execute(DemolishBuildingCommand.new(store.grid_position))
	view._process(0.2)
	_check(overlay.shown_cells().size() == shown, "a change waits for the throttle")
	view._process(1.0)
	_check(overlay.shown_cells().size() != shown or state.stockpile.warehouses().is_empty(), "then it redraws")
	_time_it(main)

	var other: Dictionary[Vector2i, Color] = {Vector2i(1, 1): Color.GREEN}
	var key: Array[Dictionary] = [{"color": Color.GREEN, "text": "other"}]
	overlay.show_view(&"other", other, key)
	view._process(10.0)
	_check(overlay.current_view() == &"other", "it leaves another view alone")
	overlay.hide_view()
	_press(true)
	_check(overlay.current_view() == SoilView.VIEW_ID, "Shift + the key is the tired soil view")
	_check(not view.is_showing(), "so the two maps never show at once")
	overlay.hide_view()
	var main_blocked := view.blocked
	view.blocked = func() -> bool: return true
	_press(false)
	_check(overlay.current_view() == &"", "the key is ignored while blocked")
	view.blocked = main_blocked
	_test_button(main)


func _test_button(main: Node) -> void:
	var panel: BuildPanel = main.get_node("UI/BuildPanel")
	var button: Button = panel.find_child("WalkMap", true, false)
	panel.walk_map_requested.connect(func() -> void: _requests += 1)
	button.pressed.emit()
	_check(_requests == 1, "the button asks for the view")
	panel.set_walk_map_pressed(true)
	_check(button.button_pressed and _requests == 1, "and can be shown as on without asking")


func _add_store(state: GameState, service: PathfindingService) -> PlacedBuilding:
	var type: BuildingDef = load("res://data/buildings/storehouse.tres")
	var area := state.map.rect()
	for y in range(area.position.y + 2, area.end.y - 4):
		for x in range(area.position.x + 2, area.end.x - 4):
			var cell := Vector2i(x, y)
			if not _is_free(state, service, Rect2i(cell - Vector2i.ONE, type.footprint + Vector2i(2, 2))):
				continue
			return state.add_building(type, cell)
	return null


func _is_free(state: GameState, service: PathfindingService, rect: Rect2i) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if not state.is_tile_buildable(cell) or not service.is_walkable(cell):
				return false
	return true


## Prints how long one walking map takes on the game's own map.
func _time_it(main: Node) -> void:
	var state: GameState = main.game_state
	_add_store(state, main.pathfinding)
	var doors: Array[Vector2i] = []
	for store in state.stockpile.warehouses():
		doors.append(store.entrance_cell())
	var area := state.map.rect()
	var started := Time.get_ticks_usec()
	var costs := WalkTimeMap.compute(main.pathfinding, area, doors)
	var computed := Time.get_ticks_usec()
	var cells: Dictionary[Vector2i, Color] = {}
	for cell in costs:
		cells[cell] = Color.WHITE
	var key: Array[Dictionary] = []
	main.map_overlay.show_view(&"timing", cells, key)
	print("map %s, %d tiles reached: search %.1f ms, drawing %.1f ms" % [area.size, costs.size(),
			(computed - started) / 1000.0, (Time.get_ticks_usec() - computed) / 1000.0])
	main.map_overlay.hide_view()


func _press(shift: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F3
	event.physical_keycode = KEY_F3
	event.shift_pressed = shift
	event.pressed = true
	root.push_input(event)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
