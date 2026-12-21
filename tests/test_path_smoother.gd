extends SceneTree
## Checks path smoothing (PathSmoother).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_path_smoother.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_short_paths_unchanged()
	_test_straight_run_collapses()
	_test_open_grass_collapses_to_two_points()
	_test_wall_keeps_corner_waypoints()
	_test_corner_is_not_cut()
	_test_road_is_not_abandoned()
	_test_line_cost_and_blocked_lines()
	_test_line_clear_between_any_points()
	_test_smoothing_never_makes_things_worse()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_state(width: int = 10, height: int = 10) -> GameState:
	return StateFactory.with_goods(MapData.new(width, height), {_wood: 9999})


func _typed(points: Array) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.assign(points)
	return result


func _test_short_paths_unchanged() -> void:
	var service := PathfindingService.new(_make_state(), _terrain)
	_check(PathSmoother.smooth(_typed([]), service).is_empty(), "an empty path stays empty")
	_check(PathSmoother.smooth(_typed([Vector2i(2, 2)]), service) == _typed([Vector2i(2, 2)]), "a one-tile path stays")
	var two := _typed([Vector2i(2, 2), Vector2i(3, 3)])
	_check(PathSmoother.smooth(two, service) == two, "a two-tile path stays")


func _test_straight_run_collapses() -> void:
	var service := PathfindingService.new(_make_state(), _terrain)
	var raw := service.find_path(Vector2i(0, 5), Vector2i(7, 5))
	var smooth := PathSmoother.smooth(raw, service)
	_check(raw.size() == 8, "the raw straight path has 8 tiles")
	_check(smooth == _typed([Vector2i(0, 5), Vector2i(7, 5)]), "a straight run becomes just its two ends")


func _test_open_grass_collapses_to_two_points() -> void:
	var service := PathfindingService.new(_make_state(), _terrain)
	var raw := service.find_path(Vector2i(0, 0), Vector2i(7, 3))
	var smooth := PathSmoother.smooth(raw, service)
	_check(smooth == _typed([Vector2i(0, 0), Vector2i(7, 3)]), "open grass: a clear line leaves only the two ends")


## A wall of houses at x = 4 from y = 0 to 4, with a gap at y = 5 and 6.
func _test_wall_keeps_corner_waypoints() -> void:
	var state := _make_state(9, 7)
	for y in 5:
		state.add_building(_house, Vector2i(4, y))
	var service := PathfindingService.new(state, _terrain)
	var raw := service.find_path(Vector2i(0, 0), Vector2i(8, 0))
	var smooth := PathSmoother.smooth(raw, service)
	_check(not raw.is_empty(), "there is a way round the wall")
	_check(smooth.size() < raw.size(), "smoothing removes waypoints (%d -> %d)" % [raw.size(), smooth.size()])
	_check(smooth.size() >= 3, "but the way round the wall keeps a bend")
	_check(smooth[0] == raw[0] and smooth[-1] == raw[-1], "start and end are kept")
	_check(PathSmoother.route_cost(smooth, service) >= 0.0, "no smoothed line crosses the wall")


## A house at (1,0): the diagonal (0,0) -> (1,1) would squeeze past its corner.
func _test_corner_is_not_cut() -> void:
	var state := GameState.new(MapData.new(3, 3))
	state.add_building(_house, Vector2i(1, 0))
	var service := PathfindingService.new(state, _terrain)
	var raw := _typed([Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)])
	_check(PathSmoother.smooth(raw, service) == raw, "a line past the corner of a building is not taken")
	_check(PathSmoother.line_cost(Vector2i(0, 0), Vector2i(1, 1), service) < 0.0, "that diagonal line counts as blocked")


## A road runs along row 1, right next to the straight grass line along row 0.
## The road is only 12% faster, so cutting back across grass would cost more:
## smoothing must keep the route on the road.
func _test_road_is_not_abandoned() -> void:
	var state := _make_state(30, 6)
	for x in range(1, 29):
		state.execute(PlaceRoadCommand.new(_road, Vector2i(x, 1)))
	var service := PathfindingService.new(state, _terrain)
	var from := Vector2i(0, 0)
	var to := Vector2i(29, 0)
	var raw := service.find_path(from, to)
	var smooth := PathSmoother.smooth(raw, service)
	_check(raw.any(func(cell: Vector2i) -> bool: return cell.y == 1), "the raw route uses the road row")
	_check(smooth.size() > 2, "smoothing keeps a bend onto the road (%d waypoints)" % smooth.size())
	_check(smooth.any(func(cell: Vector2i) -> bool: return cell.y == 1), "the smoothed route still uses the road row")
	var smooth_cost := PathSmoother.route_cost(smooth, service)
	_check(smooth_cost <= PathSmoother.route_cost(raw, service) + 0.001, "smoothing doesn't make the route dearer")
	_check(smooth_cost < PathSmoother.line_cost(from, to, service), "the smoothed route is cheaper than the direct line over grass")


func _test_line_cost_and_blocked_lines() -> void:
	var map := MapData.new(6, 3)
	map.set_tile(3, 1, MapData.Tile.WATER)
	var service := PathfindingService.new(GameState.new(map), _terrain)
	var grass := _terrain.find(MapData.Tile.GRASS).weight()
	_check(is_equal_approx(PathSmoother.line_cost(Vector2i(0, 0), Vector2i(4, 0), service), 4.0 * grass),
		"a straight line over grass costs length x grass cost")
	_check(PathSmoother.line_cost(Vector2i(0, 1), Vector2i(5, 1), service) < 0.0, "a line through water is blocked")
	_check(PathSmoother.line_cost(Vector2i(0, 2), Vector2i(5, 2), service) >= 0.0, "a line that misses the water is clear")


## The check works for points anywhere in a tile, not only tile centres.
func _test_line_clear_between_any_points() -> void:
	var map := MapData.new(8, 8)
	map.set_tile(4, 3, MapData.Tile.STONE)
	var service := PathfindingService.new(GameState.new(map), _terrain)
	_check(PathSmoother.is_line_clear(Vector2(0.2, 0.9), Vector2(7.7, 1.1), service), "a line over open grass, between off-centre points, is clear")
	_check(PathSmoother.is_line_clear(Vector2(1.1, 1.1), Vector2(1.9, 1.4), service), "a short line inside one tile is clear")
	_check(not PathSmoother.is_line_clear(Vector2(3.2, 3.5), Vector2(5.8, 3.5), service), "a line through a stone tile is blocked")
	_check(PathSmoother.is_line_clear(Vector2(3.2, 2.5), Vector2(5.8, 2.5), service), "the same line one row up is clear")
	_check(not PathSmoother.is_line_clear(Vector2(3.5, 4.5), Vector2(4.5, 3.5), service), "a line exactly through a corner next to a stone tile is blocked")
	_check(not PathSmoother.is_line_clear(Vector2(6.5, 6.5), Vector2(9.5, 6.5), service), "a line that leaves the map is blocked")
	_check(PathSmoother.is_line_clear(Vector2(0.5, 0.5), Vector2(2.5, 2.5), service) == (PathSmoother.line_cost(Vector2i(0, 0), Vector2i(2, 2), service) >= 0.0), "it agrees with line_cost between tile centres")


## On a generated map with a few roads: for many random trips the smoothed
## route keeps its ends, has only clear lines, and never costs more.
func _test_smoothing_never_makes_things_worse() -> void:
	var settings: MapSettings = load("res://data/default_map_settings.tres").duplicate()
	settings.river_count = 0   # this is about smoothing: keep the map open
	settings.ridge_count = 0
	var state := StateFactory.with_goods(MapGenerator.generate(settings), {_wood: 9999})
	for x in range(5, 40):
		state.execute(PlaceRoadCommand.new(_road, Vector2i(x, 20)))
	var service := PathfindingService.new(state, _terrain)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var trips := 0
	var all_fine := true
	for i in 60:
		var from := Vector2i(rng.randi_range(0, 63), rng.randi_range(0, 63))
		var to := Vector2i(rng.randi_range(0, 63), rng.randi_range(0, 63))
		var raw := service.find_path(from, to)
		if raw.size() < 3:
			continue
		trips += 1
		var smooth := PathSmoother.smooth(raw, service)
		var raw_cost := PathSmoother.route_cost(raw, service)
		var smooth_cost := PathSmoother.route_cost(smooth, service)
		if smooth[0] != from or smooth[-1] != to or smooth.size() > raw.size() \
				or smooth_cost < 0.0 or smooth_cost > raw_cost + 0.001:
			all_fine = false
			print("  bad trip %s -> %s: raw %d tiles cost %f, smooth %d tiles cost %f" %
				[from, to, raw.size(), raw_cost, smooth.size(), smooth_cost])
	_check(trips >= 20, "enough random trips were tested (%d)" % trips)
	_check(all_fine, "every smoothed route keeps its ends, is clear, and costs no more")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
