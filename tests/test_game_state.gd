extends SceneTree
## Checks the building placement rules in GameState.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_game_state.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")


func _initialize() -> void:
	_test_can_build_on_grass()
	_test_blocked_by_tree()
	_test_blocked_by_stone()
	_test_blocked_by_other_building()
	_test_blocked_off_map()
	_test_big_building_blocked_by_one_bad_tile()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A small all-grass map, with a tree at (2,2) and stone at (5,5).
func _make_state() -> GameState:
	var map := MapData.new(10, 10)
	map.set_tile(2, 2, MapData.Tile.TREE)
	map.set_tile(5, 5, MapData.Tile.STONE)
	# Plenty of resources, so these tests only check space.
	return StateFactory.with_goods(map, {_wood: 9999, _stone: 9999, _food: 9999})


func _test_can_build_on_grass() -> void:
	var state := _make_state()
	var placed := state.execute(PlaceBuildingCommand.new(_house, Vector2i(0, 0)))
	_check(placed and state.buildings.size() == 1, "can build on grass")


func _test_blocked_by_tree() -> void:
	var state := _make_state()
	var placed := state.execute(PlaceBuildingCommand.new(_house, Vector2i(2, 2)))
	_check(not placed and state.buildings.is_empty(), "blocked by a tree")


func _test_blocked_by_stone() -> void:
	var state := _make_state()
	_check(not state.execute(PlaceBuildingCommand.new(_house, Vector2i(5, 5))), "blocked by stone")


func _test_blocked_by_other_building() -> void:
	var state := _make_state()
	state.execute(PlaceBuildingCommand.new(_storehouse, Vector2i(7, 0)))
	var placed := state.execute(PlaceBuildingCommand.new(_house, Vector2i(8, 1)))
	_check(not placed and state.buildings.size() == 1, "blocked by another building")


func _test_blocked_off_map() -> void:
	var state := _make_state()
	# A 2x2 storehouse at (9,9) would stick out past the 10x10 map.
	_check(not state.execute(PlaceBuildingCommand.new(_storehouse, Vector2i(9, 9))), "blocked off the map")
	_check(not state.execute(PlaceBuildingCommand.new(_house, Vector2i(-1, 0))), "blocked at negative tile")


func _test_big_building_blocked_by_one_bad_tile() -> void:
	var state := _make_state()
	# Storehouse at (1,1) covers (1,1)-(2,2), and (2,2) is a tree.
	_check(not state.execute(PlaceBuildingCommand.new(_storehouse, Vector2i(1, 1))),
		"2x2 building blocked when one of its tiles is a tree")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
