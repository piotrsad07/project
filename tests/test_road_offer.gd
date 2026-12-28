extends SceneTree
## The road offered from a new building's door (RoadOffer, RoadOfferView,
## PlaceOfferedRoadCommand) and its two-step undo.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_road_offer.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")


func _initialize() -> void:
	_test_path()
	_test_undo_steps()
	await _test_view()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _state() -> GameState:
	var goods: Dictionary[ResourceDef, int] = {}
	for cost: Dictionary[ResourceDef, int] in [_house.cost, _road.cost]:
		for resource in cost:
			goods[resource] = 100
	var state := StateFactory.with_goods(MapData.new(40, 30), goods)
	state.rules = GameRulesDef.new()
	return state


func _test_path() -> void:
	var state := _state()
	var door := Vector2i(10, 10)
	_check(RoadOffer.path(state, _road, door, 15).is_empty(), "no roads, no path")
	state.add_road(load("res://data/roads/ditch.tres"), Vector2i(11, 10))
	_check(RoadOffer.path(state, _road, door, 15).is_empty(), "a ditch is not a road to join")
	state.add_road(_road, Vector2i(10, 14))
	var path := RoadOffer.path(state, _road, door, 15)
	_check(path.size() == 4 and path[0] == door and path[-1] == Vector2i(10, 13), "straight to the road, door first")
	_check(RoadOffer.path(state, _road, door, 4).size() == 4, "exactly the maximum is offered")
	_check(RoadOffer.path(state, _road, door, 3).is_empty(), "too long is not offered")
	state.add_road(_road, door)
	_check(RoadOffer.path(state, _road, door, 15).is_empty(), "a door with a road needs none")


func _test_undo_steps() -> void:
	var state := _state()
	var resource: ResourceDef = _road.cost.keys()[0]
	var place := PlaceBuildingCommand.new(_house, Vector2i(5, 5))
	state.execute(place)
	var door := place.site.entrance_cell()
	state.add_road(_road, door + Vector2i(0, 4))
	var cells := RoadOffer.path(state, _road, door, 15)
	var before := state.stockpile.total(resource)
	_check(state.execute(PlaceOfferedRoadCommand.new(_road, cells)), "offered road laid")
	_check(state.history.kind == PlacementHistory.Kind.ROAD, "the road is the last step")
	_check(state.execute(UndoPlacementCommand.new()), "first undo")
	_check(cells.all(func(cell: Vector2i) -> bool: return state.road_at(cell) == null)
			and state.buildings.has(place.site), "takes the road only")
	_check(state.stockpile.total(resource) == before, "full refund")
	_check(state.execute(UndoPlacementCommand.new()) and not state.buildings.has(place.site),
			"second undo takes the building")
	_check(not state.execute(UndoPlacementCommand.new()), "nothing after that")


func _test_view() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var view: RoadOfferView = main.road_offer
	view.set_process(false)
	var button: Button = view.find_child("RoadOfferButton", true, false)
	_check(state.rules.offered_road == _road, "the game offers dirt roads")

	var spot := _open_spot(state)
	var road_cell := PlacedBuilding.new(_house, spot).entrance_cell() + Vector2i(0, 3)
	state.add_road(_road, road_cell)

	var place := PlaceBuildingCommand.new(_house, spot, 0, true)
	state.execute(place)
	var cells := view.offered_cells()
	_check(cells.size() == 3 and button.visible and button.text.begins_with("Lay road: "), "a plan gets an offer")
	_check(cells.all(func(cell: Vector2i) -> bool: return state.road_at(cell) == null), "nothing laid yet")
	view._process(state.rules.offered_road_seconds + 0.1)
	_check(view.offered_cells().is_empty() and not button.visible and not view.accept(), "the offer runs out")

	state.execute(UndoPlacementCommand.new())
	place = PlaceBuildingCommand.new(_house, spot, 0, true)
	state.execute(place)
	state.execute(DemolishBuildingCommand.new(spot))
	_check(view.offered_cells().is_empty() and not button.visible, "demolishing ends the offer")

	var wood: ResourceDef = _road.cost.keys()[0]
	place = PlaceBuildingCommand.new(_house, spot, 0, true)
	state.execute(place)
	var had := state.stockpile.total(wood)
	state.stockpile.spend({wood: had} as Dictionary[ResourceDef, int])
	view._process(0.3)
	_check(button.visible and button.disabled and button.text.contains("not enough"), "greyed when too poor")
	_check(not view.accept() and state.road_at(cells[0]) == null, "and nothing is laid")
	StateFactory.add_virtual_warehouse(state, {wood: 20} as Dictionary[ResourceDef, int])
	view._process(0.3)
	_check(not button.disabled and button.text.contains("Enter"), "affordable again")

	# A button that kept the focus must not be pressed by the same Enter.
	var focused := Button.new()
	var presses: Array[int] = [0]
	focused.pressed.connect(func() -> void: presses[0] += 1)
	main.get_node("UI").add_child(focused)
	focused.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	_check(cells.all(func(cell: Vector2i) -> bool: return state.road_at(cell) == _road), "Enter lays it")
	_check(view.offered_cells().is_empty() and not button.visible, "and the offer goes")
	_check(presses[0] == 0, "the focused button is not pressed")
	focused.queue_free()
	state.execute(UndoPlacementCommand.new())
	_check(state.buildings.has(place.site) and view.offered_cells().is_empty(), "undone road is not offered again")
	main.queue_free()


## A house spot with clear ground in front of its door.
func _open_spot(state: GameState) -> Vector2i:
	for y in range(state.map.height):
		for x in range(state.map.width):
			var spot := Vector2i(x, y)
			var door := PlacedBuilding.new(_house, spot).entrance_cell()
			if state.can_place(_house, spot) and range(4).all(func(i: int) -> bool:
					return state.can_place_road(door + Vector2i(0, i), _road)):
				return spot
	return Vector2i.ZERO


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
