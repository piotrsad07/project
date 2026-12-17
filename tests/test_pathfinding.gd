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
	_test_far_road_is_not_worth_it()
	_test_building_blocks_path()
	_test_water_and_stone_block()
	_test_no_route_gives_empty_path()
	_test_blocked_ends_and_off_map()
	_test_updates_after_road_placed()
	_test_updates_after_building_placed()
	_test_speed_factor()
	_test_route_to_building()
	_test_building_route_cost()
	_test_nearest_walkable()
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
	return StateFactory.with_goods(map, {_wood: 9999})


func _test_tile_weights() -> void:
	var state := _make_state()
	var service := PathfindingService.new(state, _terrain)
	var grass_weight := service.get_cost(Vector2i(0, 5))
	var tree_weight := service.get_cost(Vector2i(1, 0))
	_check(is_equal_approx(grass_weight, 1.0), "grass weight is 1.0")
	_check(tree_weight == 0.0 and not service.is_walkable(Vector2i(1, 0)), "trees are solid (cost 0)")
	_check(not service.is_walkable(Vector2i(2, 0)) and service.get_cost(Vector2i(2, 0)) == 0.0, "stone is solid")
	_check(not service.is_walkable(Vector2i(3, 0)), "water is solid")
	state.execute(PlaceRoadCommand.new(_road, Vector2i(0, 5)))
	_check(is_equal_approx(_road.speed_multiplier, 1.12), "the dirt road has speed multiplier 1.12")
	_check(is_equal_approx(service.get_cost(Vector2i(0, 5)), 1.0 / 1.12), "a road tile weighs 1 / 1.12 (about 0.893)")
	_check(service.get_cost(Vector2i(0, 5)) < grass_weight, "roads weigh less than grass")


func _test_straight_path_on_grass() -> void:
	var service := PathfindingService.new(_make_state(), _terrain)
	var path := service.find_path(Vector2i(0, 5), Vector2i(4, 5))
	_check(path.size() == 5 and path[0] == Vector2i(0, 5) and path[4] == Vector2i(4, 5), "straight path on grass has 5 tiles")
	_check(path.size() < 2 or _is_connected(path), "path steps are all one tile (straight or diagonal)")


## A 20-wide strip with two channels joined at both ends: grass along the top (row 0)
## and a road along the bottom row. A stone wall fills the rows between, so the only
## ways from (0,1) to (19,1) are the two channels. `height` sets how far the bottom
## channel is (and so how many extra tiles the road route needs).
func _make_channels(height: int, with_road: bool) -> GameState:
	var map := MapData.new(20, height)
	for y in range(1, height - 1):
		for x in range(1, 19):
			map.set_tile(x, y, MapData.Tile.STONE)
	var state := StateFactory.with_goods(map, {_wood: 9999})
	if with_road:
		var bottom := height - 1
		for y in range(1, bottom + 1):
			state.execute(PlaceRoadCommand.new(_road, Vector2i(0, y)))
			state.execute(PlaceRoadCommand.new(_road, Vector2i(19, y)))
		for x in range(0, 20):
			state.execute(PlaceRoadCommand.new(_road, Vector2i(x, bottom)))
	return state


## Top channel: 21 tiles stepped, all grass = cost 21. Bottom channel (height 4): 23 steps,
## all road = 23 / 1.12 = about 20.5. The road route is longer but cheaper, so it wins.
func _test_road_beats_shorter_grass_route() -> void:
	var service := PathfindingService.new(_make_channels(4, false), _terrain)
	var before := service.find_path(Vector2i(0, 1), Vector2i(19, 1))
	_check(before.size() == 22 and before.has(Vector2i(10, 0)), "without a road the top (grass) channel is used, 21 steps")
	service = PathfindingService.new(_make_channels(4, true), _terrain)
	var after := service.find_path(Vector2i(0, 1), Vector2i(19, 1))
	_check(after.size() == 24, "with the road the chosen route is longer: 23 steps (got %d tiles)" % after.size())
	_check(after.has(Vector2i(10, 3)) and not after.has(Vector2i(10, 0)), "...and it runs along the road")
	_check(service.path_cost(after) < 21.0, "...and costs less than the grass route (%.2f < 21)" % service.path_cost(after))


## With only a 12% boost, a road that needs too many extra tiles is not worth it.
## Height 5: the road route is 25 steps = 22.3, more than the 21 of the grass route.
func _test_far_road_is_not_worth_it() -> void:
	var service := PathfindingService.new(_make_channels(5, true), _terrain)
	var path := service.find_path(Vector2i(0, 1), Vector2i(19, 1))
	_check(path.size() == 22 and path.has(Vector2i(10, 0)), "a road 12% boost can't pay for 4 extra tiles: grass is used")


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
	_check(is_equal_approx(service.speed_factor(Vector2i(1, 5)), 1.0), "speed factor on grass is 1.0")
	_check(is_equal_approx(service.speed_factor(Vector2i(0, 5)), 1.12), "speed factor on a road is 1.12")
	_check(service.speed_factor(Vector2i(1, 0)) == 0.0, "speed factor in trees is 0 (solid)")
	_check(service.speed_factor(Vector2i(2, 0)) == 0.0 and service.speed_factor(Vector2i(-1, 0)) == 0.0, "no speed on solid tiles or off the map")
	_check(is_equal_approx(service.speed_factor(Vector2i(0, 5)) * service.get_cost(Vector2i(0, 5)), 1.0), "weight is always 1 / speed factor")


func _test_route_to_building() -> void:
	var state := GameState.new(MapData.new(12, 12))
	var store: BuildingDef = load("res://data/buildings/storehouse.tres")
	var building := state.add_building(store, Vector2i(5, 5))
	var service := PathfindingService.new(state, _terrain)
	_check(service.border_cells(building).size() == 8, "a 2x2 building has 8 tiles touching it")
	var path := service.find_path_to_building(Vector2i(0, 5), building)
	_check(not path.is_empty() and path[-1] == building.entrance_cell(), "the route ends on the entrance tile, not the nearest wall (%s)" % path[-1])
	_check(building.entrance_cell() == Vector2i(5, 7), "(the storehouse's door is on its south side, left column)")
	_check(service.find_path_to_building(Vector2i(5, 7), building) == [Vector2i(5, 7)], "already on the entrance: the route is just that tile")
	var from_beside := service.find_path_to_building(Vector2i(4, 5), building)
	_check(from_beside.size() > 1 and from_beside[-1] == Vector2i(5, 7), "standing beside the building but not at the door: it still walks round to the door")
	var walled := GameState.new(MapData.new(12, 12))
	var walled_building := walled.add_building(store, Vector2i(5, 5))
	for cell in PathfindingService.new(walled, _terrain).border_cells(walled_building):
		walled.add_building(load("res://data/buildings/house.tres"), cell)
	var walled_service := PathfindingService.new(walled, _terrain)
	_check(walled_service.find_path_to_building(Vector2i(0, 5), walled_building).is_empty(), "walled in on every side: no route")


func _test_building_route_cost() -> void:
	var state := GameState.new(MapData.new(30, 12))
	var store: BuildingDef = load("res://data/buildings/storehouse.tres")
	var from_building := state.add_building(store, Vector2i(2, 2))
	var near := state.add_building(store, Vector2i(8, 2))
	var far := state.add_building(store, Vector2i(22, 2))
	var service := PathfindingService.new(state, _terrain)
	var near_cost := service.building_route_cost(from_building, near)
	var far_cost := service.building_route_cost(from_building, far)
	_check(near_cost > 0.0 and far_cost > near_cost, "a store further away costs more to walk to (%.1f < %.1f)" % [near_cost, far_cost])
	for cell in service.border_cells(far):
		state.add_building(load("res://data/buildings/house.tres"), cell)
	_check(service.building_route_cost(from_building, far) == -1.0, "a store that is walled in has cost -1")


func _test_nearest_walkable() -> void:
	var map := MapData.new(8, 8)
	map.set_tile(4, 4, MapData.Tile.STONE)
	var service := PathfindingService.new(GameState.new(map), _terrain)
	_check(service.nearest_walkable(Vector2i(2, 2)) == Vector2i(2, 2), "a walkable tile is its own nearest")
	var found: Variant = service.nearest_walkable(Vector2i(4, 4))
	_check(found != null and service.is_walkable(found) and maxi(absi(found.x - 4), absi(found.y - 4)) == 1, "from a stone tile: a walkable tile right next to it")
	var all_stone := MapData.new(4, 4)
	for y in 4:
		for x in 4:
			all_stone.set_tile(x, y, MapData.Tile.STONE)
	var blocked := PathfindingService.new(GameState.new(all_stone), _terrain)
	_check(blocked.nearest_walkable(Vector2i(1, 1)) == null, "no walkable tile anywhere: null")


func _test_diagonal_shortcut() -> void:
	var service := PathfindingService.new(_make_state(), _terrain)
	var path := service.find_path(Vector2i(0, 5), Vector2i(4, 9))
	_check(path.size() == 5, "open grass: a diagonal route takes 5 tiles, not 9 (got %d)" % path.size())
	_check(is_equal_approx(service.path_cost(path), 4.0 * sqrt(2.0)), "diagonal steps cost sqrt(2) times the tile weight")


## A building at (1,0) blocks the diagonal step (0,0) -> (1,1): its corner touches the path.
func _test_no_corner_cutting() -> void:
	var state := GameState.new(MapData.new(3, 3))
	var service := PathfindingService.new(state, _terrain)
	state.add_building(_house, Vector2i(1, 0))
	var path := service.find_path(Vector2i(0, 0), Vector2i(1, 1))
	_check(path == [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)], "no diagonal step past the corner of a building")
	_check(is_equal_approx(service.path_cost(path), 2.0), "the detour costs two straight steps")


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
