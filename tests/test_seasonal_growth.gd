extends SceneTree
## Saplings and empty berry bushes grow at the season's growth multiplier: nothing in winter,
## faster in summer, slower in autumn, and unchanged (x1) when the clock has no seasons.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_seasonal_growth.gd

var _failures: int = 0
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _seasons: SeasonCatalog = load("res://data/season_catalog.tres")

const SAPLING_CELL := Vector2i(5, 5)
const BUSH_CELL := Vector2i(8, 5)


func _initialize() -> void:
	_test_winter_stops_growth()
	_test_spring_is_normal()
	_test_summer_is_faster()
	_test_autumn_is_slower()
	_test_no_seasons_is_normal()
	_test_winter_then_spring_grows()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A growth service on a grass map with one sapling and one empty bush. `with_seasons` false
## gives a clock with no season catalog. `season_name` picks the time of year.
func _make_growth(with_seasons: bool, season_name: StringName) -> TileGrowthService:
	var clock_def := GameClockDef.new()
	if with_seasons:
		clock_def.season_catalog = _seasons
	var state := GameState.new(MapData.new(20, 12))
	state.clock = GameClock.new(clock_def)
	state.clock.total_hours = _hours_in(season_name)
	var service := PathfindingService.new(state, _terrain)
	var growth := TileGrowthService.new(state, service)
	state.set_tile(SAPLING_CELL, MapData.Tile.SAPLING)
	state.set_tile(BUSH_CELL, MapData.Tile.BERRY_BUSH_EMPTY)
	return growth


## A game hour inside the given season (3 days of 24 hours each, spring first).
func _hours_in(season_name: StringName) -> float:
	var order: Array[StringName] = [&"spring", &"summer", &"autumn", &"winter"]
	return float(order.find(season_name) * 72 + 12)


func _test_winter_stops_growth() -> void:
	var growth := _make_growth(true, &"winter")
	var sapling_before := growth.time_left(SAPLING_CELL)
	var bush_before := growth.time_left(BUSH_CELL)
	growth.tick(100000.0)
	_check(growth.is_growing(SAPLING_CELL) and growth.is_growing(BUSH_CELL), "in winter nothing finishes growing")
	_check(is_equal_approx(growth.time_left(SAPLING_CELL), sapling_before), "the sapling timer stands still in winter")
	_check(is_equal_approx(growth.time_left(BUSH_CELL), bush_before), "the bush timer stands still in winter")


func _test_spring_is_normal() -> void:
	var growth := _make_growth(true, &"spring")
	var before := growth.time_left(SAPLING_CELL)
	growth.tick(10.0)
	_check(is_equal_approx(growth.time_left(SAPLING_CELL), before - 10.0), "in spring a timer runs at x1")


func _test_summer_is_faster() -> void:
	var growth := _make_growth(true, &"summer")
	var before := growth.time_left(SAPLING_CELL)
	var bush_before := growth.time_left(BUSH_CELL)
	growth.tick(10.0)
	_check(is_equal_approx(growth.time_left(SAPLING_CELL), before - 12.0), "in summer the sapling grows x1.2")
	_check(is_equal_approx(growth.time_left(BUSH_CELL), bush_before - 12.0), "in summer the bush regrows x1.2")


func _test_autumn_is_slower() -> void:
	var growth := _make_growth(true, &"autumn")
	var before := growth.time_left(SAPLING_CELL)
	growth.tick(10.0)
	_check(is_equal_approx(growth.time_left(SAPLING_CELL), before - 6.0), "in autumn the sapling grows x0.6")


func _test_no_seasons_is_normal() -> void:
	var growth := _make_growth(false, &"winter")
	var before := growth.time_left(SAPLING_CELL)
	growth.tick(10.0)
	_check(is_equal_approx(growth.time_left(SAPLING_CELL), before - 10.0), "with no seasons a timer runs at x1")


## The same sapling does not move in winter, then grows once spring comes.
func _test_winter_then_spring_grows() -> void:
	var growth := _make_growth(true, &"winter")
	var state: GameState = growth._state
	growth.tick(100000.0)
	_check(state.map.get_tile(SAPLING_CELL.x, SAPLING_CELL.y) == MapData.Tile.SAPLING, "the sapling is still a sapling after winter ticks")
	state.clock.total_hours = _hours_in(&"spring")
	growth.tick(100000.0)
	_check(state.map.get_tile(SAPLING_CELL.x, SAPLING_CELL.y) == MapData.Tile.TREE, "in spring it grows into a tree")
	_check(state.map.get_tile(BUSH_CELL.x, BUSH_CELL.y) == MapData.Tile.BERRY_BUSH, "and the empty bush is full again")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
