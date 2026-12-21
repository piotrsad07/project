extends SceneTree
## Workers walk in the rules, with no scene: WorkerSystem.move_workers moves them along their
## routes at their speed, arrivals are handled there (no pretending the walk), they face the
## door they came to, and the stuck safety net works without any visible worker.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_walking.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_haul_by_walking()
	_test_woodcutter_by_walking()
	_test_speed_and_rescue()
	_test_drawn_position_is_smooth()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## Runs the whole game loop (rules and walking) in small steps until `done` is true.
func _run(system: WorkerSystem, done: Callable, seconds: float) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		system.tick(0.05)
		system.move_workers(0.05)
		passed += 0.05
	return passed


func _test_haul_by_walking() -> void:
	var state := GameState.new(MapData.new(30, 14))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var source := state.add_building(StateFactory.timed_producer(_cutter), Vector2i(2, 2))
	var store := state.add_building(_storehouse, Vector2i(20, 8))
	source.storage.add_produced(_wood, 10)
	var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
	var arrivals: Array[Vector2] = []
	worker.arrived.connect(func() -> void: arrivals.append(worker.walker.heading))
	var seconds := _run(system, func() -> bool: return store.storage.get_amount(_wood) == 10, 120.0)
	_check(store.storage.get_amount(_wood) == 10, "the hauler walked the wood to the storehouse by itself (%.1f s)" % seconds)
	_check(worker.state == Worker.State.IDLE and not worker.is_walking(), "then it is idle and standing")
	_check(worker.tile == store.entrance_cell(), "it stands on the storehouse's entrance")
	var door := store.door_direction()
	_check(arrivals.size() == 2 and arrivals[-1].is_equal_approx(Vector2(-door.x, -door.y)), "on arrival it faces the door")
	_check(seconds > 10.0, "walking takes time (it is not a teleport)")


func _test_woodcutter_by_walking() -> void:
	var map := MapData.new(30, 20)
	map.set_tile(2, 9, MapData.Tile.TREE)
	var state := GameState.new(map)
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 2))
	state.add_building(_storehouse, Vector2i(20, 12))
	var worker := system.spawn_worker_at(_unit, Vector2i(12, 4))
	state.execute(AssignWorkerCommand.new(worker, cutter))
	var tree: TreeDef = (load("res://data/terrain/trees.tres") as TerrainDef).tree
	var seconds := _run(system, func() -> bool: return cutter.storage.get_amount(_wood) >= tree.wood_amount, 200.0)
	_check(cutter.storage.get_amount(_wood) >= tree.wood_amount, "a woodcutter walked, chopped and carried all the logs home by itself (%.1f s)" % seconds)
	_check(state.map.get_tile(2, 9) == MapData.Tile.STUMP, "the tree is a stump")


func _test_speed_and_rescue() -> void:
	var state := GameState.new(MapData.new(20, 10))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var store := state.add_building(_storehouse, Vector2i(15, 2))
	var worker := system.spawn_worker_at(_unit, Vector2i(1, 5))
	worker.plan_route_to(store, service)
	system.move_workers(1.0)
	_check(is_equal_approx(worker.walker.position.distance_to(Worker.tile_centre(Vector2i(1, 5))), _unit.move_speed),
			"in 1 s it walks move_speed (%.2f) tiles" % _unit.move_speed)
	var wall := BuildingDef.new()
	wall.id = &"wall"
	var stuck := worker.tile
	state.add_building(wall, stuck)
	system.move_workers(0.0)
	_check(service.is_walkable(worker.tile) and worker.tile != stuck, "a worker on a solid tile is rescued to a walkable one")
	_check(worker.walker.position.is_equal_approx(Worker.tile_centre(worker.tile)), "and stands in its middle")


## At 1x and 60 fps a frame (about 0.017 s) is shorter than a simulation slice (0.05 s). The
## rules only move in whole slices, so the DRAWN position is blended between the last two
## slices: it then changes a little every frame, never in jumps every third frame.
func _test_drawn_position_is_smooth() -> void:
	var state := GameState.new(MapData.new(30, 14))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var worker := system.spawn_worker_at(_unit, Vector2i(2, 5))
	worker.route = [Vector2i(2, 5), Vector2i(20, 5)]
	worker.route_changed.emit()
	var clock := state.clock
	var frame := 1.0 / 60.0
	var last := worker.walker.shown_position()
	var biggest_jump := 0.0
	var smallest_move := INF
	var jumps_in_rules := 0
	var last_rules := worker.walker.position
	for i in 120:
		for step in clock.sim_steps(clock.advance(frame)):
			system.tick(step)
			system.move_workers(step)
		system.set_render_blend(clock.slice_fraction())
		var shown := worker.walker.shown_position()
		biggest_jump = maxf(biggest_jump, shown.distance_to(last))
		if i > 5:
			smallest_move = minf(smallest_move, shown.distance_to(last))
		if worker.walker.position != last_rules:
			jumps_in_rules += 1
			last_rules = worker.walker.position
		last = shown
	var per_frame := _unit.move_speed * frame
	_check(jumps_in_rules < 60, "(setup) the rules only move in slices: %d of 120 frames" % jumps_in_rules)
	_check(smallest_move > per_frame * 0.5, "the drawn worker moves on every frame (smallest step %.4f tiles, a frame's worth is %.4f)" % [smallest_move, per_frame])
	_check(biggest_jump < per_frame * 2.0, "and never jumps (biggest step %.4f tiles)" % biggest_jump)
	worker.walker.stop()
	_check(worker.walker.shown_position() == worker.walker.position, "standing still it is drawn exactly where it is")
	_check(clock.slice_fraction() >= 0.0 and clock.slice_fraction() <= 1.0, "the slice fraction stays between 0 and 1")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
