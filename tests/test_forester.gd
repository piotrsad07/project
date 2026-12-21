extends SceneTree
## Foresters planting trees: which tile they pick (stumps first, then the cheapest grass to walk
## to, never a road, building, door, worn path, water, stone, worker, route-cutting tile or log
## pile), spot reservation, saplings growing into solid trees after the tree's grow time (and
## waiting while a worker stands on them), woodcutters ignoring saplings, "No room to plant",
## the worker labels, and the whole loop with real walking.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_forester.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _forester: BuildingDef = load("res://data/buildings/forester.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _log_pile: BuildingDef = load("res://data/buildings/log_pile.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _forest_tree: TreeDef = load("res://data/trees/forest_tree.tres")
var _plant_work: PlantTreesWork = load("res://data/work/plant_trees.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_spot_choice()
	_test_refused_tiles()
	_test_saplings_count_as_trees()
	_test_outside_radius_never_chosen()
	_test_reservation()
	_test_growth()
	_test_growth_waits_for_worker()
	_test_woodcutters_ignore_saplings()
	_test_no_room_to_plant()
	_test_labels()
	_test_full_loop_by_walking()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x20 grass map with a forester at (2, 2) (tiles x 2-3, y 2-3, door tile (2, 4),
## work radius 8 from the footprint's middle).
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var growth: TileGrowthService
	var spots: PlantingSpots
	var forester: PlacedBuilding


func _make_world(map: MapData = null) -> World:
	var world := World.new()
	world.state = GameState.new(map if map != null else MapData.new(30, 20))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.growth = world.system.workplaces.growth
	world.spots = world.growth.spots
	world.forester = world.state.add_building(_forester, Vector2i(2, 2))
	return world


## A forester worker assigned while standing at the door, so it is inside at once.
func _worker_inside(world: World, building: PlacedBuilding) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, building.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, building))
	return worker


## Pretends the worker walked its whole route.
func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


## Runs the rules (no walking) until the worker is in this state (at most `seconds`).
func _tick_until(world: World, worker: Worker, state: Worker.State, seconds: float = 20.0) -> bool:
	var passed := 0.0
	while worker.state != state and passed < seconds:
		world.system.tick(0.25)
		passed += 0.25
	return worker.state == state


## Runs the whole game loop (rules and walking) in small steps until `done` is true.
func _run(system: WorkerSystem, done: Callable, seconds: float) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		system.tick(0.05)
		system.move_workers(0.05)
		passed += 0.05
	return passed


func _tile(world: World, cell: Vector2i) -> MapData.Tile:
	return world.state.map.get_tile(cell.x, cell.y)


func _spot_of(worker: Worker) -> Vector2i:
	var task := worker.task as PlantTreeTask
	return task.spot if task != null else Vector2i(-1, -1)


func _walk_cost(world: World, from: Vector2i, cell: Vector2i) -> float:
	return world.service.path_cost(world.service.find_path_next_to(from, cell))


func _test_spot_choice() -> void:
	var world := _make_world()
	var door := world.forester.entrance_cell()
	var stump := Vector2i(2, 9)
	var nearer_grass := Vector2i(5, 6)
	world.state.set_tile(stump, MapData.Tile.STUMP)
	_check(world.spots.is_plantable(stump), "a free stump in range is plantable")
	_check(world.spots.is_plantable(nearer_grass), "a plain grass tile in range is plantable")
	_check(_walk_cost(world, door, nearer_grass) < _walk_cost(world, door, stump), "(setup) the grass tile is nearer to walk to than the stump")
	var found := world.spots.find_nearest(world.forester, door)
	_check(not found.is_empty() and found["cell"] == stump, "a stump is picked before nearer grass (got %s)" % [found.get("cell")])
	if not found.is_empty():
		var stand: Vector2i = (found["path"] as Array)[-1]
		_check(stand != stump and absi(stand.x - stump.x) + absi(stand.y - stump.y) == 1, "the route ends beside the spot, never on it")
	# Without stumps, the grass tile that is cheapest to walk next to wins.
	world.state.set_tile(stump, MapData.Tile.GRASS)
	var grass := world.spots.find_nearest(world.forester, door)
	var best := INF
	for cell in world.spots.spots_in_range(world.forester):
		var path := world.service.find_path_next_to(door, cell)
		if not path.is_empty():
			best = minf(best, world.service.path_cost(path))
	_check(not grass.is_empty() and is_equal_approx(_walk_cost(world, door, grass["cell"]), best), "among grass, the cheapest walk wins (%.2f)" % best)
	_check(not grass.is_empty() and _tile(world, grass["cell"]) == MapData.Tile.GRASS, "the picked tile is grass")


func _test_refused_tiles() -> void:
	var world := _make_world()
	var road := Vector2i(8, 5)
	world.state.add_road(_road, road)
	_check(not world.spots.is_plantable(road), "no planting on a road")
	_check(not world.spots.is_plantable(Vector2i(3, 3)), "no planting on a building tile")
	_check(not world.spots.is_plantable(world.forester.entrance_cell()), "no planting on an entrance tile")
	_check(not world.spots.is_plantable(Vector2i(1, 4)), "no planting beside an entrance")
	_check(not world.spots.is_plantable(Vector2i(3, 5)), "no planting diagonally next to an entrance")
	var worn := Vector2i(6, 1)
	world.service.set_wear_speed(worn, 1.08)
	_check(not world.spots.is_plantable(worn), "no planting on a worn path")
	var water := Vector2i(0, 7)
	world.state.set_tile(water, MapData.Tile.WATER)
	_check(not world.spots.is_plantable(water), "no planting on water")
	var stone := Vector2i(7, 3)
	world.state.set_tile(stone, MapData.Tile.STONE)
	_check(not world.spots.is_plantable(stone), "no planting on stone")
	var worker_tile := Vector2i(9, 4)
	world.system.spawn_worker_at(_unit, worker_tile)
	_check(not world.spots.is_plantable(worker_tile), "no planting where a worker stands")
	# A 1-wide gap between two stones: a tree there would cut the way through.
	var gap := Vector2i(9, 7)
	world.state.set_tile(Vector2i(9, 6), MapData.Tile.STONE)
	world.state.set_tile(Vector2i(9, 8), MapData.Tile.STONE)
	_check(TreeService.in_work_radius(_forester, Vector2i(2, 2), 0, gap), "(setup) the gap is inside the work radius")
	_check(not world.spots.is_plantable(gap), "no planting in a 1-wide gap that would cut a route")
	# A stump with a log pile on it.
	var piled := Vector2i(6, 8)
	world.state.set_tile(piled, MapData.Tile.STUMP)
	var goods: Dictionary[ResourceDef, int] = {_wood: 5}
	world.state.add_pile(_log_pile, piled, 0, goods)
	_check(not world.spots.is_plantable(piled), "no planting on a stump with a log pile on it")
	_check(world.spots.is_plantable(Vector2i(5, 6)), "an ordinary grass tile is still plantable")
	var in_range := world.spots.spots_in_range(world.forester)
	for refused in [road, Vector2i(3, 3), world.forester.entrance_cell(), worn, water, stone, worker_tile, gap, piled]:
		_check(not in_range.has(refused), "%s is not listed as a spot" % [refused])


## Three stones under (8, 6): a tree there is fine while (8, 5) is open, but not once a sapling
## stands on (8, 5), because both would grow into a wall between the tiles left and right.
func _test_saplings_count_as_trees() -> void:
	var world := _make_world()
	for x in [7, 8, 9]:
		world.state.set_tile(Vector2i(x, 7), MapData.Tile.STONE)
	var cell := Vector2i(8, 6)
	_check(world.spots.is_plantable(cell), "(setup) with open grass above, (8, 6) is plantable")
	world.state.set_tile(Vector2i(8, 5), MapData.Tile.SAPLING)
	_check(not world.spots.is_plantable(cell), "a spot that would close a gap once the sapling beside it grows is refused")
	world.state.set_tile(Vector2i(8, 5), MapData.Tile.GRASS)
	var worker := world.system.spawn_worker_at(_unit, Vector2i(12, 12))
	_check(world.spots.reserve(Vector2i(8, 5), worker), "(setup) a forester claims (8, 5)")
	_check(not world.spots.is_plantable(cell), "a spot claimed by a forester counts as a tree too")


func _test_outside_radius_never_chosen() -> void:
	var world := _make_world()
	var far_stump := Vector2i(3, 14)
	world.state.set_tile(far_stump, MapData.Tile.STUMP)
	_check(not TreeService.in_work_radius(_forester, Vector2i(2, 2), 0, far_stump), "(setup) the stump is outside the work radius")
	var found := world.spots.find_nearest(world.forester, world.forester.entrance_cell())
	_check(not found.is_empty() and found["cell"] != far_stump, "a stump outside the radius is never chosen")
	var outside := 0
	for cell in world.spots.spots_in_range(world.forester):
		if not TreeService.in_work_radius(_forester, Vector2i(2, 2), 0, cell):
			outside += 1
	_check(outside == 0, "every listed spot is inside the work radius")
	_check(not world.spots.spots_in_range(world.forester).has(Vector2i(20, 15)), "a far grass tile is not listed")


func _test_reservation() -> void:
	var world := _make_world()
	var second_building := world.state.add_building(_forester, Vector2i(6, 2))
	var first := _worker_inside(world, world.forester)
	var second := _worker_inside(world, second_building)
	_tick_until(world, first, Worker.State.TO_SPOT)
	_tick_until(world, second, Worker.State.TO_SPOT)
	_check(first.state == Worker.State.TO_SPOT and second.state == Worker.State.TO_SPOT, "both foresters set off")
	var spot_a := _spot_of(first)
	var spot_b := _spot_of(second)
	_check(spot_a != spot_b, "two foresters never get the same spot (%s, %s)" % [spot_a, spot_b])
	_check(world.spots.reserved_by(spot_a) == first and world.spots.reserved_by(spot_b) == second, "each spot is reserved by its forester")
	_check(not world.spots.reserve(spot_a, second), "a spot reserved by one can't be reserved by another")
	world.spots.release(spot_a)
	_check(not world.spots.is_reserved(spot_a), "release frees the spot")
	_check(world.spots.reserve(spot_a, second), "then another worker can reserve it")


func _test_growth() -> void:
	var world := _make_world()
	var worker := _worker_inside(world, world.forester)
	_tick_until(world, worker, Worker.State.TO_SPOT)
	var spot := _spot_of(worker)
	_walk(worker, world)
	_check(worker.state == Worker.State.PLANTING, "beside the spot it plants")
	world.system.tick(_plant_work.plant_time_seconds - 0.5)
	_check(_tile(world, spot) != MapData.Tile.SAPLING, "nothing is planted before plant_time is up")
	world.system.tick(0.6)
	_check(_tile(world, spot) == MapData.Tile.SAPLING, "after plant_time the tile is a sapling")
	_check(world.growth.is_growing(spot) and world.growth.sapling_count() == 1, "the sapling is growing")
	_check(world.service.is_walkable(spot), "a sapling can be walked over")
	_check(not world.spots.is_reserved(spot), "planting releases the spot")
	var grow := _forest_tree.grow_time_seconds
	world.system.tick(grow - 1.0)
	_check(_tile(world, spot) == MapData.Tile.SAPLING, "just before grow_time (%.0f s) it is still a sapling" % grow)
	world.system.tick(1.0)
	_check(_tile(world, spot) == MapData.Tile.TREE, "after grow_time it is a tree")
	_check(not _terrain.find(MapData.Tile.TREE).walkable and not world.service.is_walkable(spot), "the grown tree is solid")
	_check(not world.growth.is_growing(spot) and world.growth.sapling_count() == 0, "it is no longer growing")
	_check(world.system.workplaces.trees.tree_at(spot) != null, "woodcutters can chop the grown tree")


func _test_growth_waits_for_worker() -> void:
	var world := _make_world()
	var spot := Vector2i(6, 8)
	world.spots.plant(spot, _forest_tree)
	_check(_tile(world, spot) == MapData.Tile.SAPLING and world.growth.is_growing(spot), "(setup) a sapling is growing")
	var standing := world.system.spawn_worker_at(_unit, spot)
	world.system.tick(_forest_tree.grow_time_seconds + 1.0)
	_check(_tile(world, spot) == MapData.Tile.SAPLING, "while a worker stands on it, the sapling waits")
	_check(world.growth.is_growing(spot), "it is still growing")
	standing.tile = spot + Vector2i(1, 0)
	world.system.tick(0.1)
	_check(_tile(world, spot) == MapData.Tile.TREE, "once the worker steps off, it becomes a tree on the next tick")


func _test_woodcutters_ignore_saplings() -> void:
	var world := _make_world()
	var cutter := world.state.add_building(_cutter, Vector2i(8, 2))
	var sapling := Vector2i(9, 8)
	world.state.set_tile(sapling, MapData.Tile.SAPLING)
	_check(TreeService.in_work_radius(_cutter, Vector2i(8, 2), 0, sapling), "(setup) the sapling is in the woodcutter's radius")
	_check(world.system.workplaces.trees.tree_at(sapling) == null, "a sapling is not a tree for woodcutters")
	var woodcutter := _worker_inside(world, cutter)
	world.system.tick(2.0)
	_check(woodcutter.state == Worker.State.AT_WORKPLACE, "a woodcutter with only a sapling in range stays inside")
	_check(cutter.status == "No trees", "its building says No trees")


func _test_no_room_to_plant() -> void:
	# All stone except the forester's tiles and its door: nowhere to plant.
	var map := MapData.new(30, 20)
	for y in map.height:
		for x in map.width:
			map.set_tile(x, y, MapData.Tile.STONE)
	for cell in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(2, 4)]:
		map.set_tile(cell.x, cell.y, MapData.Tile.GRASS)
	var world := _make_world(map)
	var worker := _worker_inside(world, world.forester)
	world.system.tick(2.0)
	_check(world.spots.spots_in_range(world.forester).is_empty(), "(setup) no plantable tile in range")
	_check(worker.state == Worker.State.AT_WORKPLACE and worker.route.is_empty(), "with no room it stays inside")
	_check(world.forester.status == "No room to plant", "the building says No room to plant")
	_check(worker.state_text() == "Idle: no room to plant", "the worker's label says it is idle")
	# A dead-end corridor: (2, 7) at its end is plantable (it blocks nobody).
	for cell in [Vector2i(2, 5), Vector2i(2, 6), Vector2i(2, 7)]:
		world.state.set_tile(cell, MapData.Tile.GRASS)
	world.system.tick(1.0)
	_check(worker.state == Worker.State.TO_SPOT and _spot_of(worker) == Vector2i(2, 7), "a spot appears: it sets off to (2, 7)")
	_check(world.forester.status == "", "and the warning goes")


func _test_labels() -> void:
	var world := _make_world()
	var worker := _worker_inside(world, world.forester)
	_tick_until(world, worker, Worker.State.TO_SPOT)
	_check(worker.state == Worker.State.TO_SPOT and worker.task is PlantTreeTask, "a forester walks to its spot with a PlantTreeTask")
	_check(worker.state_text() == "Going to plant", "its label says Going to plant")
	_walk(worker, world)
	_check(worker.state == Worker.State.PLANTING, "beside the spot it is PLANTING")
	_check(worker.state_text() == "Planting", "its label says Planting")


func _test_full_loop_by_walking() -> void:
	var world := _make_world()
	var worker := world.system.spawn_worker_at(_unit, Vector2i(14, 10))
	world.state.execute(AssignWorkerCommand.new(worker, world.forester))
	var planted: Array[Vector2i] = []
	var stood_on: Array[Vector2i] = []
	world.state.tile_changed.connect(func(cell: Vector2i) -> void:
		if planted.is_empty() and _tile(world, cell) == MapData.Tile.SAPLING:
			planted.append(cell)
			stood_on.append(worker.tile))
	var seconds := _run(world.system, func() -> bool: return not planted.is_empty(), 90.0)
	_check(not planted.is_empty(), "the forester walked to work, then out, and planted a sapling (%.1f s)" % seconds)
	if planted.is_empty():
		return
	var spot := planted[0]
	_check(stood_on[0] != spot, "it never stood on the spot when planting")
	_check(absi(stood_on[0].x - spot.x) + absi(stood_on[0].y - spot.y) == 1, "it stood right beside the spot")
	_check(TreeService.in_work_radius(_forester, Vector2i(2, 2), 0, spot), "the spot is inside the work radius")
	_run(world.system, func() -> bool: return _tile(world, spot) == MapData.Tile.TREE, _forest_tree.grow_time_seconds + 30.0)
	_check(_tile(world, spot) == MapData.Tile.TREE, "the sapling grew into a tree")
	_check(not world.service.is_walkable(spot) and world.service.is_walkable(worker.tile), "the tree is solid and the forester is not stuck in it")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
