extends SceneTree
## Checks tile weights and pathfinding (PathfindingService).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_pathfinding.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_tile_weights()
	_test_straight_path_on_grass()
	_test_road_beats_shorter_grass_route()
	_test_building_blocks_path()
	_test_water_and_stone_block()
	_test_no_route_gives_empty_path()
	_test_blocked_ends_and_off_map()
	_test_updates_after_road_placed()
	_test_updates_after_building_placed()
	_test_speed_factor()
	_test_diagonal_shortcut()
	_test_no_corner_cutting()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A map of grass with a tree at (1,0), stone at (2,0) and water at (3,0).
func _make_state(width: int = 10, height: int = 10) -> GameState:
	var map := MapData.new(width, height)
	map.set_tile(1, 0, MapData.Tile.TREE)
	map.set_tile(2, 0, MapData.Tile.STONE)
	map.set_tile(3, 0, MapData.Tile.WATER)
	return GameState.new(map, {_wood: 9999})


func _test_tile_weights() -> void:
	var state := _make_state()
	var service := PathfindingService.new(state, _terrain)
	var grass_cost := service.get_cost(Vector2i(0, 5))
	var tree_cost := service.get_cost(Vector2i(1, 0))
	_check(grass_cost == _terrain.find(MapData.Tile.GRASS).movement_cost, "grass weight comes from the terrain data")
	_check(tree_cost > grass_cost, "trees are slower than grass")
	_check(not service.is_walkable(Vector2i(2, 0)) and service.get_cost(Vector2i(2, 0)) == 0.0, "stone is solid")
	_check(not service.is_walkable(Vector2i(3, 0)), "water is solid")
	state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 5)))
	_check(service.get_cost(Vector2i(0, 5)) == _road.movement_cost, "a road tile gets the road weight")
	_check(_road.movement_cost < grass_cost, "roads cost less than grass")


func _test_straight_path_on_grass() -> void:
	var service := PathfindingService.new(_make_state(), _terrain)
	var path := service.find_path(Vector2i(0, 5), Vector2i(4, 5))
	_check(path.size() == 5 and path[0] == Vector2i(0, 5) and path[4] == Vector2i(4, 5), "straight path on grass has 5 tiles")
	_check(path.size() < 2 or _is_connected(path), "path steps are all one tile (straight or diagonal)")


## Start (0,2), end (8,2). Straight line over grass costs 8 steps x grass.
## A road along row 4 is 12 steps (2 down, 8 across, 2 up) but cheaper per step.
func _test_road_beats_shorter_grass_route() -> void:
	var state := _make_state()
	var service := PathfindingService.new(state, _terrain)
	var from := Vector2i(0, 2)
	var to := Vector2i(8, 2)
	var before := service.find_path(from, to)
	_check(before.size() == 9, "before the road: the shortest route is 9 tiles")
	for x in range(0, 9):
		state.execute(PlaceRoadCommand.new(_road, Vector2i(x, 4)))
	state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 3)))
	state.execute(PlaceRoadCommand.new(_road, Vector2i(8, 3)))
	state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 2)))
	state.execute(PlaceRoadCommand.new(_road, Vector2i(8, 2)))
	var after := service.find_path(from, to)
	_check(after.size() > before.size(), "with the road: the chosen route is longer (%d tiles)" % after.size())
	_check(service.path_cost(after) < service.path_cost(before), "...but it costs less")
	_check(after.has(Vector2i(4, 4)), "...and it runs along the road")


func _test_building_blocks_path() -> void:
	var state := _make_state(7, 3)
	var service := PathfindingService.new(state, _terrain)
	state.execute(PlaceBuildingCommand.new(_house, Vector2i(3, 1)))
	var path := service.find_path(Vector2i(0, 1), Vector2i(6, 1))
	_check(not path.is_empty(), "a route exists around a building")
	_check(not path.has(Vector2i(3, 1)), "the route does not go through the building")
	_check(not service.is_walkable(Vector2i(3, 1)), "a building tile is solid")


func _test_water_and_stone_block() -> void:
	var map := MapData.new(5, 3)
	for y in 3:
		map.set_tile(2, y, MapData.Tile.WATER)
	var service := PathfindingService.new(GameState.new(map), _terrain)
	_check(service.find_path(Vector2i(0, 1), Vector2i(4, 1)).is_empty(), "a wall of water blocks the route")


func _test_no_route_gives_empty_path() -> void:
	var state := _make_state(5, 3)
	var service := PathfindingService.new(state, _terrain)
	# Walls of buildings are 1x1 houses in a column through the whole map.
	for y in 3:
		state.add_building(_house, Vector2i(2, y))
	_check(service.find_path(Vector2i(0, 1), Vector2i(4, 1)).is_empty(), "buildings across the whole map: no route")


func _test_blocked_ends_and_off_map() -> void:
	var state := _make_state()
	var service := PathfindingService.new(state, _terrain)
	_check(service.find_path(Vector2i(0, 5), Vector2i(2, 0)).is_empty(), "no route to a stone tile")
	_check(service.find_path(Vector2i(3, 0), Vector2i(0, 5)).is_empty(), "no route from a water tile")
	_check(service.find_path(Vector2i(0, 5), Vector2i(20, 20)).is_empty(), "no route to a tile off the map")
	_check(service.find_path(Vector2i(-1, 0), Vector2i(0, 5)).is_empty(), "no route from a tile off the map")


func _test_updates_after_road_placed() -> void:
	var state := _make_state()
	var service := PathfindingService.new(state, _terrain)
	var cost_before := service.path_cost(service.find_path(Vector2i(0, 5), Vector2i(6, 5)))
	for x in range(0, 7):
		state.execute(PlaceRoadCommand.new(_road, Vector2i(x, 5)))
	var cost_after := service.path_cost(service.find_path(Vector2i(0, 5), Vector2i(6, 5)))
	_check(cost_after < cost_before, "placing a road makes the same trip cheaper")


func _test_updates_after_building_placed() -> void:
	var state := _make_state(5, 3)
	var service := PathfindingService.new(state, _terrain)
	_check(service.is_walkable(Vector2i(2, 1)), "tile is walkable before the building")
	state.execute(PlaceBuildingCommand.new(_house, Vector2i(2, 1)))
	_check(not service.is_walkable(Vector2i(2, 1)), "tile is solid right after the building is placed")
	_check(not service.find_path(Vector2i(0, 1), Vector2i(4, 1)).has(Vector2i(2, 1)), "routes now avoid the building")


func _test_speed_factor() -> void:
	var state := _make_state()
	var service := PathfindingService.new(state, _terrain)
	state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 5)))
	_check(is_equal_approx(service.speed_factor(Vector2i(1, 5)), 1.0), "speed factor on grass is 1")
	var grass := _terrain.find(MapData.Tile.GRASS).movement_cost
	_check(is_equal_approx(service.speed_factor(Vector2i(0, 5)), grass / _road.movement_cost), "speed factor on a road is grass cost / road cost")
	_check(service.speed_factor(Vector2i(0, 5)) > 1.0, "units are faster on roads")
	_check(service.speed_factor(Vector2i(1, 0)) < 1.0, "units are slower in trees")
	_check(service.speed_factor(Vector2i(2, 0)) == 0.0 and service.speed_factor(Vector2i(-1, 0)) == 0.0, "no speed on solid tiles or off the map")


func _test_diagonal_shortcut() -> void:
	var service := PathfindingService.new(_make_state(), _terrain)
	var path := service.find_path(Vector2i(0, 5), Vector2i(4, 9))
	_check(path.size() == 5, "open grass: a diagonal route takes 5 tiles, not 9 (got %d)" % path.size())
	_check(is_equal_approx(service.path_cost(path), 4.0 * sqrt(2.0) * 2.0), "diagonal steps cost sqrt(2) times the tile weight")


## A building at (1,0) blocks the diagonal step (0,0) -> (1,1): its corner touches the path.
func _test_no_corner_cutting() -> void:
	var state := GameState.new(MapData.new(3, 3))
	var service := PathfindingService.new(state, _terrain)
	state.add_building(_house, Vector2i(1, 0))
	var path := service.find_path(Vector2i(0, 0), Vector2i(1, 1))
	_check(path == [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "no diagonal step past the corner of a building")
	_check(service.path_cost(path) == 4.0, "the detour costs two straight steps")


func _is_connected(path: Array[Vector2i]) -> bool:
	for i in range(1, path.size()):
		var step := path[i] - path[i - 1]
		if maxi(absi(step.x), absi(step.y)) != 1:
			return false
	return true


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
