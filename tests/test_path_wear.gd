extends SceneTree
## Checks the path wear rules: counting steps, decay, stages up and down, weights, and
## that only open grass wears.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_path_wear.gd

var _failures: int = 0
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _def: PathWearDef = load("res://data/path_wear.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _worker_type: UnitDef = load("res://data/units/worker.tres")

class Setup:
	var state: GameState
	var service: PathfindingService
	var wear: PathWearSystem
	var events: Array = []


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_counting_steps()
	_test_decay()
	_test_moving_up_and_down_stages()
	_test_weight_matches_the_stage()
	_test_speed_factor_matches_the_stage()
	_test_non_grass_never_wears()
	_test_road_and_building_clear_wear()
	_test_routes_prefer_worn_tiles()
	_test_workers_wear_the_tiles_they_enter()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 12x12 map of grass with one tree (3,3), stone (4,3) and water (5,3).
func _make() -> Setup:
	var setup := Setup.new()
	var map := MapData.new(12, 12)
	map.set_tile(3, 3, MapData.Tile.TREE)
	map.set_tile(4, 3, MapData.Tile.STONE)
	map.set_tile(5, 3, MapData.Tile.WATER)
	setup.state = GameState.new(map)
	setup.service = PathfindingService.new(setup.state, _terrain)
	setup.wear = PathWearSystem.new(setup.state, setup.service, _def)
	setup.wear.stage_changed.connect(func(cell: Vector2i, old_stage: int, new_stage: int) -> void:
		setup.events.append([cell, old_stage, new_stage]))
	return setup


func _steps(setup: Setup, cell: Vector2i, times: int) -> void:
	for i in times:
		setup.wear.record_step(cell)


func _test_counting_steps() -> void:
	var s := _make()
	var cell := Vector2i(1, 1)
	_check(s.wear.count_at(cell) == 0.0, "a fresh tile has no steps")
	s.wear.record_step(cell)
	_check(s.wear.count_at(cell) == 1.0, "one step adds 1")
	_steps(s, cell, 4)
	_check(s.wear.count_at(cell) == 5.0, "five steps count 5")
	_check(s.wear.count_at(Vector2i(2, 1)) == 0.0, "other tiles are not affected")
	s.wear.record_step(Vector2i(2, 1))
	_check(s.wear.count_at(Vector2i(2, 1)) == 1.0 and s.wear.count_at(cell) == 5.0, "each tile counts for itself")
	_check(s.events.is_empty(), "below the first threshold no stage signal is sent")


func _test_decay() -> void:
	var s := _make()
	var cell := Vector2i(1, 1)
	_steps(s, cell, 10)
	s.wear.tick(10.0)
	_check(is_equal_approx(s.wear.count_at(cell), 10.0 - 10.0 * _def.decay_per_second), "10 seconds take decay_per_second x 10 steps away (%.2f)" % s.wear.count_at(cell))
	s.wear.tick(100000.0)
	_check(s.wear.count_at(cell) == 0.0, "after a long time the count is 0, never below")
	_check(s.wear.counts().is_empty(), "and the empty tile is forgotten")
	s.wear.tick(5.0)
	_check(s.wear.count_at(cell) == 0.0, "ticking with nothing worn does nothing")


func _test_moving_up_and_down_stages() -> void:
	var s := _make()
	var cell := Vector2i(1, 1)
	var first := _def.stages[1].threshold
	var second := _def.stages[2].threshold
	_steps(s, cell, int(first) - 1)
	_check(s.wear.stage_at(cell) == 0 and s.events.is_empty(), "just below the first threshold it is still grass")
	s.wear.record_step(cell)
	_check(s.wear.stage_at(cell) == 1, "reaching the first threshold makes it trampled")
	_check(s.events.size() == 1 and s.events[0] == [cell, 0, 1], "and sends stage_changed(cell, 0, 1) once")
	_steps(s, cell, 3)
	_check(s.events.size() == 1, "more steps in the same stage send nothing")
	_steps(s, cell, int(second - first) - 3)
	_check(s.wear.stage_at(cell) == 2 and s.events.back() == [cell, 1, 2], "reaching the second threshold makes it a dirt path")
	# Down again: let decay take it just below the second threshold, then below the first.
	s.wear.tick((s.wear.count_at(cell) - second + 0.5) / _def.decay_per_second)
	_check(s.wear.stage_at(cell) == 1 and s.events.back() == [cell, 2, 1], "decay below the second threshold goes back to trampled")
	s.wear.tick((s.wear.count_at(cell) - first + 0.5) / _def.decay_per_second)
	_check(s.wear.stage_at(cell) == 0 and s.events.back() == [cell, 1, 0], "decay below the first threshold goes back to grass")
	var events_before := s.events.size()
	s.wear.tick(1.0)
	_check(s.events.size() == events_before, "and then it stays quiet")


func _test_weight_matches_the_stage() -> void:
	var s := _make()
	var cell := Vector2i(1, 1)
	_check(is_equal_approx(s.service.get_cost(cell), 1.0), "plain grass weighs 1.0")
	for stage in range(1, _def.stages.size()):
		_steps(s, cell, int(_def.stages[stage].threshold) - int(s.wear.count_at(cell)))
		_check(s.wear.stage_at(cell) == stage, "(setup) the tile is at stage %d" % stage)
		_check(is_equal_approx(s.service.get_cost(cell), 1.0 / _def.stages[stage].speed_multiplier), "stage '%s': weight is 1 / %.2f (%.4f)" % [_def.stages[stage].display_name, _def.stages[stage].speed_multiplier, s.service.get_cost(cell)])
	s.wear.tick(1.0e6)
	_check(is_equal_approx(s.service.get_cost(cell), 1.0), "back at grass the weight is 1.0 again")


func _test_speed_factor_matches_the_stage() -> void:
	var s := _make()
	var cell := Vector2i(1, 1)
	_check(s.service.speed_factor(cell) == 1.0, "plain grass: speed 1.0")
	_steps(s, cell, int(_def.stages[2].threshold))
	_check(is_equal_approx(s.service.speed_factor(cell), _def.stages[2].speed_multiplier), "a dirt path: speed from its stage")
	var worn_time := _time_to_walk(s.service, cell)
	var plain_time := _time_to_walk(s.service, Vector2i(8, 8))
	_check(worn_time < plain_time and is_equal_approx(plain_time / worn_time, _def.stages[2].speed_multiplier), "a unit crosses a worn tile faster, by the stage's multiplier")
	_check(s.service.speed_factor(cell) < _road.speed_multiplier, "but never as fast as a road")


## Seconds a unit at speed 1 tile/s takes to cross one tile.
func _time_to_walk(service: PathfindingService, cell: Vector2i) -> float:
	return 1.0 / service.speed_factor(cell)


func _test_non_grass_never_wears() -> void:
	var s := _make()
	s.state.add_road(_road, Vector2i(6, 6))
	s.state.add_building(_house, Vector2i(8, 8))
	var blocked: Array[Vector2i] = [Vector2i(6, 6), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(8, 8), Vector2i(-1, -1), Vector2i(50, 50)]
	for cell in blocked:
		_steps(s, cell, 100)
		_check(s.wear.count_at(cell) == 0.0 and s.wear.stage_at(cell) == 0, "tile %s never wears" % cell)
	_check(s.events.is_empty(), "and no stage signal is ever sent for them")
	_check(is_equal_approx(s.service.get_cost(Vector2i(6, 6)), _road.weight()), "a road keeps its own weight")
	_check(not s.service.is_walkable(Vector2i(3, 3)), "a tree tile stays solid")
	_check(not s.service.is_walkable(Vector2i(4, 3)) and not s.service.is_walkable(Vector2i(8, 8)), "stone and building tiles stay solid")


func _test_road_and_building_clear_wear() -> void:
	var s := _make()
	var road_cell := Vector2i(1, 1)
	_steps(s, road_cell, int(_def.stages[2].threshold))
	s.state.add_road(_road, road_cell)
	_check(s.wear.count_at(road_cell) == 0.0 and s.wear.stage_at(road_cell) == 0, "a road laid on a worn tile clears its wear")
	_check(s.events.back() == [road_cell, 2, 0], "and sends stage_changed back to 0")
	_check(is_equal_approx(s.service.get_cost(road_cell), _road.weight()) and is_equal_approx(s.service.speed_factor(road_cell), _road.speed_multiplier), "the tile now has the road's weight and speed, not a worn one")
	var building_cell := Vector2i(8, 8)
	_steps(s, building_cell, int(_def.stages[1].threshold))
	s.state.add_building(_house, building_cell)
	_check(s.wear.count_at(building_cell) == 0.0, "a building on a worn tile clears its wear")


## A worn tile is cheaper, so of two equally long routes the one over it wins.
## (0,6) -> (2,7) can go through (1,6) or through (1,7): same length on plain grass.
func _test_routes_prefer_worn_tiles() -> void:
	var s := _make()
	var plain_path := s.service.find_path(Vector2i(0, 6), Vector2i(2, 7))
	var plain_middle := plain_path[1]
	var other_middle := Vector2i(1, 7) if plain_middle == Vector2i(1, 6) else Vector2i(1, 6)
	_check(plain_path.size() == 3 and (plain_middle == Vector2i(1, 6) or plain_middle == Vector2i(1, 7)), "(setup) on plain grass the route goes through (1,6) or (1,7): %s" % [plain_path])
	_steps(s, other_middle, int(_def.stages[2].threshold))
	var worn_path := s.service.find_path(Vector2i(0, 6), Vector2i(2, 7))
	_check(worn_path.size() == 3 and worn_path[1] == other_middle, "after wearing the other tile, the route goes over it (%s)" % [worn_path])
	s.wear.tick(1.0e6)
	_check(s.service.get_cost(other_middle) == 1.0, "when the wear fades, the tile is plain again")

func _test_workers_wear_the_tiles_they_enter() -> void:
	var s := _make()
	var system := WorkerSystem.new(s.state, s.service)
	system.wear = s.wear
	var home := s.state.add_building(_house, Vector2i(8, 1))
	var worker := system.spawn_worker(_worker_type, home)
	_check(worker != null, "(setup) a worker was spawned")
	var start := worker.tile
	_check(s.wear.count_at(start) == 0.0, "spawning does not count as a step")
	var entered: Array[Vector2i] = []
	worker.tile_entered.connect(func(cell: Vector2i) -> void: entered.append(cell))
	worker.tile = start
	_check(entered.is_empty() and s.wear.count_at(start) == 0.0, "staying on the same tile is not a step")
	worker.tile = Vector2i(2, 2)
	worker.tile = Vector2i(2, 2)
	worker.tile = Vector2i(3, 2)
	_check(entered == [Vector2i(2, 2), Vector2i(3, 2)], "tile_entered fires once per change")
	_check(s.wear.count_at(Vector2i(2, 2)) == 1.0 and s.wear.count_at(Vector2i(3, 2)) == 1.0, "and each entered tile gets one footstep")
	worker.tile = Vector2i(4, 3)
	_check(s.wear.count_at(Vector2i(4, 3)) == 0.0, "walking onto a solid tile (stone) adds no wear")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
