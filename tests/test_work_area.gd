extends SceneTree
## The player-chosen work area of woodcutters and foresters: the default matches the old circle,
## a chosen rectangle limits which trees are chopped and where saplings are planted, refused
## cases (no work radius, construction site, empty or too far), reservations outside the new area
## are released, saplings keep growing, and the work_area_changed signals.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_work_area.gd

var _failures: int = 0
var _forester: BuildingDef = load("res://data/buildings/forester.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")

## Chosen area used in several tests: 5 x 5 tiles to the east of the building at (2, 2).
const EAST := Rect2i(8, 1, 5, 5)


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_default_is_old_circle()
	_test_area_limits_trees()
	_test_area_limits_planting()
	_test_refused_cases()
	_test_reach_limit()
	_test_reservation_released()
	_test_saplings_keep_growing()
	_test_signals()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x20 grass map with a building at (2, 2) (tiles x 2-3, y 2-3, door (2, 4), footprint
## middle (3, 3)) and trees on the given tiles.
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var building: PlacedBuilding


func _make_world(type: BuildingDef, trees: Array[Vector2i] = []) -> World:
	var map := MapData.new(30, 20)
	for cell in trees:
		map.set_tile(cell.x, cell.y, MapData.Tile.TREE)
	var world := World.new()
	world.state = GameState.new(map)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.building = world.state.add_building(type, Vector2i(2, 2))
	return world


func _worker_inside(world: World) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, world.building.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, world.building))
	return worker


func _tick_until(world: World, worker: Worker, state: Worker.State, seconds: float = 20.0) -> bool:
	var passed := 0.0
	while worker.state != state and passed < seconds:
		world.system.tick(0.25)
		passed += 0.25
	return worker.state == state


func _test_default_is_old_circle() -> void:
	var world := _make_world(_cutter)
	var building := world.building
	_check(not building.has_custom_work_area, "a new building has no chosen work area")
	var same := true
	for y in range(-8, 20):
		for x in range(-8, 30):
			var cell := Vector2i(x, y)
			if building.is_in_work_area(cell) != TreeService.in_work_radius(_cutter, building.grid_position, 0, cell):
				same = false
	_check(same, "the default work area is the old circle, tile for tile")
	_check(building.work_area_cells() == TreeService.work_area(_cutter, building.grid_position, 0), "the default area's tiles are the old circle's tiles")


func _test_area_limits_trees() -> void:
	var near := Vector2i(5, 8)    # inside the circle, outside EAST
	var east := Vector2i(9, 3)    # inside the circle and inside EAST
	var world := _make_world(_cutter, [near, east])
	_check(world.system.workplaces.trees.free_trees_in_range(world.building).size() == 2, "by default both trees are in range")
	_check(world.state.execute(SetWorkAreaCommand.new(world.building, EAST)), "a rectangle in reach is accepted")
	var trees := world.system.workplaces.trees
	_check(trees.free_trees_in_range(world.building) == [east], "only the tree inside the chosen area is in range")
	var found := trees.find_nearest(world.building, world.building.entrance_cell())
	_check(not found.is_empty() and found["cell"] == east, "the woodcutter picks the tree inside the area, though another is nearer")
	var worker := _worker_inside(world)
	_tick_until(world, worker, Worker.State.TO_TREE)
	_check(worker.state == Worker.State.TO_TREE and worker.tree_cell == east, "an assigned woodcutter walks to the tree inside the area")


func _test_area_limits_planting() -> void:
	var world := _make_world(_forester)
	world.state.execute(SetWorkAreaCommand.new(world.building, EAST))
	var spots := world.system.workplaces.growth.spots
	var in_range := spots.spots_in_range(world.building)
	var all_inside := true
	for cell in in_range:
		if not EAST.has_point(cell):
			all_inside = false
	_check(in_range.size() > 0 and all_inside, "planting spots are only inside the chosen area")
	var found := spots.find_nearest(world.building, world.building.entrance_cell())
	_check(not found.is_empty() and EAST.has_point(found["cell"]), "the forester's chosen spot is inside the area")
	var worker := _worker_inside(world)
	_tick_until(world, worker, Worker.State.TO_SPOT)
	var task := worker.task as PlantTreeTask
	_check(task != null and EAST.has_point(task.spot), "an assigned forester walks to a spot inside the area")


func _test_refused_cases() -> void:
	var world := _make_world(_cutter)
	_check(not world.state.execute(SetWorkAreaCommand.new(world.building, Rect2i(8, 1, 0, 5))), "an empty rectangle (no width) is refused")
	_check(not world.state.execute(SetWorkAreaCommand.new(world.building, Rect2i(8, 1, 5, 0))), "an empty rectangle (no height) is refused")
	_check(not world.state.execute(SetWorkAreaCommand.new(world.building, Rect2i(8, 1, -3, 5))), "a rectangle with negative size is refused")
	_check(not world.state.execute(SetWorkAreaCommand.new(null, EAST)), "no building is refused")
	_check(not world.building.has_custom_work_area, "refused commands change nothing")
	var home := world.state.add_building(_house, Vector2i(12, 12))
	_check(not world.state.execute(SetWorkAreaCommand.new(home, EAST)), "a building without a work radius is refused")
	var site := world.state.add_construction_site(_cutter, Vector2i(12, 2))
	_check(not world.state.execute(SetWorkAreaCommand.new(site, EAST)), "a construction site is refused")
	var gone := world.state.add_building(_cutter, Vector2i(18, 12))
	world.state.remove_building(gone)
	_check(not world.state.execute(SetWorkAreaCommand.new(gone, EAST)), "a demolished building is refused")


func _test_reach_limit() -> void:
	var world := _make_world(_cutter)
	# Footprint middle is (3, 3), max_work_distance 20: tile (22, 0) has its middle 19.6 away.
	_check(world.state.execute(SetWorkAreaCommand.new(world.building, Rect2i(22, 0, 1, 1))), "a tile just inside max_work_distance is accepted")
	_check(not world.state.execute(SetWorkAreaCommand.new(world.building, Rect2i(24, 0, 1, 1))), "a tile beyond max_work_distance is refused")
	_check(not world.state.execute(SetWorkAreaCommand.new(world.building, Rect2i(2, 2, 24, 3))), "a rectangle with one far corner is refused whole")
	_check(world.building.work_area == Rect2i(22, 0, 1, 1), "the refused rectangles left the old area in place")


func _test_reservation_released() -> void:
	var near := Vector2i(5, 8)
	var east := Vector2i(9, 3)
	var world := _make_world(_cutter, [near, east])
	var trees := world.system.workplaces.trees
	var worker := _worker_inside(world)
	_tick_until(world, worker, Worker.State.TO_TREE)
	_check(worker.tree_cell == near and trees.is_reserved(near), "the woodcutter first claims the nearer tree")
	world.state.execute(SetWorkAreaCommand.new(world.building, EAST))
	_check(not trees.is_reserved(near), "the claim on the tree outside the new area is released")
	_check(not (worker.task is ChopTreeTask), "the woodcutter gave up that tree")
	_tick_until(world, worker, Worker.State.TO_TREE)
	_check(worker.state == Worker.State.TO_TREE and worker.tree_cell == east and trees.reserved_by(east) == worker, "it then goes for the tree inside the area")
	world.state.execute(SetWorkAreaCommand.new(world.building, EAST))
	_check(trees.reserved_by(east) == worker and worker.task is ChopTreeTask, "choosing the same area again keeps a claim inside it")


func _test_saplings_keep_growing() -> void:
	var world := _make_world(_forester)
	var sapling := Vector2i(5, 8)   # outside EAST
	world.state.set_tile(sapling, MapData.Tile.SAPLING)
	world.state.execute(SetWorkAreaCommand.new(world.building, EAST))
	world.system.workplaces.growth.tick(500.0)
	_check(world.state.map.get_tile(sapling.x, sapling.y) == MapData.Tile.TREE, "a sapling outside the new area still grows into a tree")


func _test_signals() -> void:
	var world := _make_world(_cutter)
	var state_hits: Array[PlacedBuilding] = []
	world.state.work_area_changed.connect(func(b: PlacedBuilding) -> void: state_hits.append(b))
	var own_hits := [0]
	world.building.work_area_changed.connect(func() -> void: own_hits[0] += 1)
	world.state.execute(SetWorkAreaCommand.new(world.building, Rect2i(8, 1, 5, 0)))
	_check(state_hits.is_empty() and own_hits[0] == 0, "a refused command sends no signal")
	world.state.execute(SetWorkAreaCommand.new(world.building, EAST))
	_check(state_hits == [world.building], "GameState.work_area_changed fires with the building")
	_check(own_hits[0] == 1, "PlacedBuilding.work_area_changed fires once")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
