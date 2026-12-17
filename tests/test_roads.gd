extends SceneTree
## Checks the road placement rules (PlaceRoadCommand).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_roads.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")


func _initialize() -> void:
	_test_road_on_grass_pays_cost()
	_test_road_sends_signal()
	_test_road_blocked_by_terrain()
	_test_road_blocked_by_building()
	_test_road_blocked_by_road()
	_test_road_blocked_off_map()
	_test_road_needs_resources()
	_test_building_blocked_by_road()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A small all-grass map, with a tree at (2,2), stone at (5,5) and water at (7,7).
func _make_state(wood: int = 9999) -> GameState:
	var map := MapData.new(10, 10)
	map.set_tile(2, 2, MapData.Tile.TREE)
	map.set_tile(5, 5, MapData.Tile.STONE)
	map.set_tile(7, 7, MapData.Tile.WATER)
	return StateFactory.with_goods(map, {_wood: wood})


func _test_road_on_grass_pays_cost() -> void:
	var state := _make_state(10)
	var placed := state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 0)))
	_check(placed and state.road_at(Vector2i(0, 0)) == _road, "road can go on grass")
	_check(state.stockpile.total(_wood) == 10 - _road.cost[_wood], "road cost was paid")


func _test_road_sends_signal() -> void:
	var state := _make_state()
	var heard: Array[Vector2i] = []
	state.road_placed.connect(func(cell: Vector2i, _r: RoadDef) -> void: heard.append(cell))
	state.execute(PlaceRoadCommand.new(_road, Vector2i(3, 4)))
	_check(heard == [Vector2i(3, 4)], "road_placed signal is sent with the tile")


func _test_road_blocked_by_terrain() -> void:
	var state := _make_state()
	_check(not state.execute(PlaceRoadCommand.new(_road, Vector2i(2, 2))), "no road on a tree")
	_check(not state.execute(PlaceRoadCommand.new(_road, Vector2i(5, 5))), "no road on stone")
	_check(not state.execute(PlaceRoadCommand.new(_road, Vector2i(7, 7))), "no road on water")


func _test_road_blocked_by_building() -> void:
	var state := _make_state()
	state.execute(PlaceBuildingCommand.new(_house, Vector2i(0, 0)))
	_check(not state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 0))), "no road on a building")


func _test_road_blocked_by_road() -> void:
	var state := _make_state(10)
	state.execute(PlaceRoadCommand.new(_road, Vector2i(1, 1)))
	var wood_after_first := state.stockpile.total(_wood)
	_check(not state.execute(PlaceRoadCommand.new(_road, Vector2i(1, 1))), "no second road on the same tile")
	_check(state.stockpile.total(_wood) == wood_after_first, "refused road costs nothing")


func _test_road_blocked_off_map() -> void:
	var state := _make_state()
	_check(not state.execute(PlaceRoadCommand.new(_road, Vector2i(-1, 0))), "no road at a negative tile")
	_check(not state.execute(PlaceRoadCommand.new(_road, Vector2i(10, 3))), "no road past the map edge")


func _test_road_needs_resources() -> void:
	var state := _make_state(0)
	var placed := state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 0)))
	_check(not placed and state.road_at(Vector2i(0, 0)) == null, "no road without enough wood")


func _test_building_blocked_by_road() -> void:
	var state := _make_state()
	state.execute(PlaceRoadCommand.new(_road, Vector2i(4, 1)))
	_check(not state.execute(PlaceBuildingCommand.new(_house, Vector2i(4, 1))), "no building on a road")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
