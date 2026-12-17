extends SceneTree
## Checks workers and jobs end to end in the rules (no scene, no drawing):
## spawning from houses, production, posting jobs, the work loop, delivery,
## and releasing a job that gets blocked.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_workers.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_house_spawns_a_worker()
	_test_production_fills_the_store()
	_test_planning_posts_jobs_to_a_store_once()
	_test_full_work_loop_and_delivery()
	_test_two_workers_take_different_jobs()
	_test_blocked_before_pickup_releases_the_job()
	_test_blocked_while_carrying_returns_the_goods()
	_test_route_is_replanned_when_a_way_remains()
	_test_state_text()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x14 grass map with a woodcutter (x 2-3, y 2-3) holding 20 wood and a storehouse
## (x 20-21, y 8-9). The pathfinding service is made first, then the worker system.
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var cutter: PlacedBuilding
	var store: PlacedBuilding


func _make_world(with_wood: bool = true) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 14))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.cutter = world.state.add_building(_cutter, Vector2i(2, 2))
	world.store = world.state.add_building(_storehouse, Vector2i(20, 8))
	if with_wood:
		world.cutter.storage.add_produced(_wood, 20)
	return world


func _add_house(world: World, x: int, y: int) -> PlacedBuilding:
	return world.state.add_building(_house, Vector2i(x, y))


## Pretends the worker walked its whole route.
func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


func _test_house_spawns_a_worker() -> void:
	var world := _make_world()
	var spawned: Array[Worker] = []
	world.system.worker_spawned.connect(func(worker: Worker) -> void: spawned.append(worker))
	var house := _add_house(world, 8, 8)
	_check(world.system.workers.size() == 1 and spawned.size() == 1, "placing a house spawns one worker")
	var worker := world.system.workers[0]
	_check(worker.home == house and worker.state == Worker.State.IDLE and worker.type.carry_capacity == 10, "it is an idle worker of the house's unit type")
	_check(world.service.border_cells(house).has(worker.tile), "it starts on a tile beside the house")
	_check(world.system.workers.size() == 1, "the woodcutter and storehouse spawned nobody")
	_add_house(world, 12, 8)
	_check(world.system.workers.size() == 2, "a second house adds a second worker")


func _test_production_fills_the_store() -> void:
	var world := _make_world(false)
	world.system.tick(10.0)
	_check(world.cutter.storage.get_amount(_wood) == 5, "10 seconds: the woodcutter made 5 wood")
	world.system.tick(60.0)
	_check(world.cutter.storage.get_amount(_wood) == 20, "it stops at its 20 wood capacity")
	world.cutter.storage.reserve_take(_wood, 20)
	world.cutter.storage.take_reserved(_wood, 10)
	world.system.tick(5.0)
	_check(world.cutter.storage.get_amount(_wood) == 10, "no burst of saved-up wood after being full")


func _test_planning_posts_jobs_to_a_store_once() -> void:
	var world := _make_world()
	world.system.plan_jobs()
	var jobs := world.system.board.open_jobs()
	_check(jobs.size() == 2 and jobs[0].amount == 10, "20 wood becomes two jobs of 10")
	_check(jobs[0].source == world.cutter and jobs[0].target == world.store, "from the woodcutter to the storehouse, not to another producer")
	world.system.plan_jobs()
	_check(world.system.board.open_jobs().size() == 2, "planning again doesn't post the same wood twice")


func _test_full_work_loop_and_delivery() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	_check(worker.try_claim(world.system.board, world.service), "an idle worker claims a job")
	_check(worker.state == Worker.State.TO_PICKUP and not worker.route.is_empty(), "it heads for the pickup")
	_check(world.service.border_cells(world.cutter).has(worker.route[-1]), "the route ends beside the woodcutter")
	_walk(worker, world)
	_check(worker.state == Worker.State.TO_TARGET and worker.carried_amount == 10, "at the pickup it takes 10 wood")
	_check(world.cutter.storage.get_amount(_wood) == 10, "the woodcutter has 10 left")
	_check(world.service.border_cells(world.store).has(worker.route[-1]), "the new route ends beside the storehouse")
	_check(world.store.storage.get_amount(_wood) == 0, "nothing has been delivered yet")
	_walk(worker, world)
	_check(world.store.storage.get_amount(_wood) == 10, "delivery adds 10 wood to the storehouse")
	_check(worker.state == Worker.State.IDLE and worker.carried_amount == 0 and worker.job == null, "the worker is idle again with empty hands")
	_check(world.system.board.claimed_jobs().is_empty() and world.system.board.open_jobs().size() == 1, "the finished job is gone, the other one is still open")
	_check(world.store.storage.free_space(_wood) == 180, "room is counted correctly (200 - 10 in - 10 still promised)")


func _test_two_workers_take_different_jobs() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	_add_house(world, 12, 8)
	world.system.plan_jobs()
	var first := world.system.workers[0]
	var second := world.system.workers[1]
	first.try_claim(world.system.board, world.service)
	second.try_claim(world.system.board, world.service)
	_check(first.job != null and second.job != null and first.job != second.job, "two idle workers claim two different jobs")
	_check(world.system.board.open_jobs().is_empty(), "no job is left open")


## Walls the woodcutter in with houses after a worker has claimed its job.
func _test_blocked_before_pickup_releases_the_job() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	var job := worker.job
	for cell in world.service.border_cells(world.cutter):
		world.state.add_building(_wall_def(), cell)
	_check(worker.state == Worker.State.IDLE and worker.job == null, "walled in: the worker gives up the job and goes idle")
	_check(job.state == Job.State.OPEN and job.claimed_by == null and world.system.board.open_jobs().has(job), "the job is back on the board")
	_check(world.cutter.storage.available_to_take(_wood) == 0 and world.cutter.storage.get_amount(_wood) == 20, "its wood stays promised and untouched")


func _test_blocked_while_carrying_returns_the_goods() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	_walk(worker, world)
	_check(worker.state == Worker.State.TO_TARGET and world.cutter.storage.get_amount(_wood) == 10, "picked up 10 wood")
	var job := worker.job
	for cell in world.service.border_cells(world.store):
		world.state.add_building(_wall_def(), cell)
	_check(worker.state == Worker.State.IDLE and worker.carried_amount == 0, "the storehouse is walled in: the worker drops the job")
	_check(world.cutter.storage.get_amount(_wood) == 20, "the carried wood went back to the woodcutter")
	_check(job.state == Job.State.OPEN and world.cutter.storage.available_to_take(_wood) == 0, "the job is open again and its wood is promised again")


func _test_route_is_replanned_when_a_way_remains() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	var routes_heard: Array[int] = [0]
	worker.route_changed.connect(func() -> void: routes_heard[0] += 1)
	var blocked_tile := worker.route[0]
	for cell in worker.route:
		if cell != worker.tile and cell != worker.route[-1]:
			blocked_tile = cell
			break
	world.state.add_building(_wall_def(), blocked_tile)
	_check(worker.state == Worker.State.TO_PICKUP and routes_heard[0] == 1, "a building on the way: the worker plans a new route")
	_check(not worker.route.has(blocked_tile), "the new route avoids the new building")


func _test_state_text() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	_check(worker.state_text() == "Idle", "label text while idle")
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	_check(worker.state_text() == "To pickup", "label text on the way to the pickup")
	_walk(worker, world)
	_check(worker.state_text() == "Carrying 10 wood", "label text while carrying")


## A cheap 1x1 building to wall things in with: the house, without its worker.
func _wall_def() -> BuildingDef:
	var wall := BuildingDef.new()
	wall.id = &"wall"
	return wall


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
