extends SceneTree
## Checks workers and jobs end to end in the rules (no scene, no drawing):
## spawning from houses, production, posting jobs, the work loop, delivery,
## and releasing a job that gets blocked.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_workers.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
## Makes wood on a timer (the real woodcutter chops trees; see test_woodcutting).
var _cutter: BuildingDef = StateFactory.timed_producer(load("res://data/buildings/woodcutter.tres"))
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_homeless_move_into_a_house()
	_test_production_fills_the_store()
	_test_planning_posts_jobs_to_a_store_once()
	_test_full_work_loop_and_delivery()
	_test_two_workers_take_different_jobs()
	_test_blocked_before_pickup_releases_the_job()
	_test_blocked_while_carrying_returns_the_goods()
	_test_route_is_replanned_when_a_way_remains()
	_test_release_tells_the_visible_worker_to_stop()
	_test_no_building_on_a_worker()
	_test_target_store_is_chosen_by_walking_cost()
	_test_unreachable_stores_are_never_chosen()
	_test_open_job_is_cancelled_when_target_unreachable()
	_test_claimed_jobs_are_cancelled_when_target_unreachable()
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


## A house with one resident already living in it (houses no longer spawn anyone).
func _add_house(world: World, x: int, y: int) -> PlacedBuilding:
	var house := world.state.add_building(_house, Vector2i(x, y))
	world.system.spawn_worker(_unit, house)
	return house


## Pretends the worker walked its whole route.
func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


func _test_homeless_move_into_a_house() -> void:
	var world := _make_world()
	var spawned: Array[Worker] = []
	world.system.worker_spawned.connect(func(newcomer: Worker) -> void: spawned.append(newcomer))
	var house := world.state.add_building(_house, Vector2i(8, 8))
	_check(world.system.workers.is_empty() and spawned.is_empty(), "placing a house spawns nobody")
	var worker := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	_check(worker.home == null and worker.type.carry_capacity == 10, "a settler with no home is homeless")
	world.system.settle_homeless()
	_check(worker.home == house and worker.state == Worker.State.IDLE, "it moves into the free adult bed")
	_check(world.system.workers.size() == 1, "the woodcutter and storehouse spawned nobody")


func _test_production_fills_the_store() -> void:
	var world := _make_world(false)
	# One woodcutter works inside (a worker assigned while standing at the door goes straight in).
	var woodsman := world.system.spawn_worker_at(_unit, world.cutter.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(woodsman, world.cutter))
	world.system.tick(10.0)
	_check(world.cutter.storage.get_amount(_wood) == 5, "10 seconds: the woodcutter made 5 wood")
	world.system.tick(200.0)
	_check(world.cutter.storage.get_amount(_wood) == 75, "it stops at its 75 wood capacity")
	world.cutter.storage.reserve_take(_wood, 75)
	world.cutter.storage.take_reserved(_wood, 10)
	world.system.tick(5.0)
	_check(world.cutter.storage.get_amount(_wood) == 65, "no burst of saved-up wood after being full")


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
	_check(world.store.storage.free_space(_wood) == 190, "room is counted correctly (200 - 10 in; the other job promises nothing yet)")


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
	_check(world.cutter.storage.available_to_take(_wood) == 20 and world.cutter.storage.get_amount(_wood) == 20, "its wood is untouched and no longer promised")


func _test_blocked_while_carrying_returns_the_goods() -> void:
	# The worker itself is boxed in while the target is fine: the job reopens, the wood goes back.
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	_walk(worker, world)
	_check(worker.state == Worker.State.TO_TARGET and world.cutter.storage.get_amount(_wood) == 10, "picked up 10 wood")
	var job := worker.job
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var cell: Vector2i = worker.tile + offset
		if world.state.is_on_map(cell) and world.service.is_walkable(cell):
			world.state.add_building(_wall_def(), cell)
	_check(worker.state == Worker.State.IDLE and worker.carried_amount == 0, "boxed in while carrying: the worker drops the job")
	_check(world.cutter.storage.get_amount(_wood) == 20, "the carried wood went back to the woodcutter")
	_check(job.state == Job.State.OPEN and world.cutter.storage.available_to_take(_wood) == 20, "the job is open again and its wood is free again")


func _test_route_is_replanned_when_a_way_remains() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	var routes_heard: Array[int] = [0]
	worker.route_changed.connect(func() -> void: routes_heard[0] += 1)
	# Block a tile in the middle of the real path (the smoothed route may only list its ends).
	var raw := world.service.find_path(worker.tile, worker.route[-1])
	var blocked_tile := raw[int(raw.size() / 2.0)]
	world.state.add_building(_wall_def(), blocked_tile)
	_check(worker.state == Worker.State.TO_PICKUP and routes_heard[0] == 1, "a building on the way: the worker plans a new route")
	_check(not worker.route.has(blocked_tile), "the new route avoids the new building")


## Finding 1: when a job is released, `route_changed` is sent with an empty route,
## so whatever draws the worker stops walking the old route.
func _test_release_tells_the_visible_worker_to_stop() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	var heard: Array[bool] = []   # one entry per route_changed: was the route empty?
	worker.route_changed.connect(func() -> void: heard.append(worker.route.is_empty()))
	for cell in world.service.border_cells(world.cutter):
		world.state.add_building(_wall_def(), cell)
	_check(worker.state == Worker.State.IDLE and heard.has(true), "released while walking to the pickup: an empty route is announced")
	# And again while carrying.
	var world2 := _make_world()
	_add_house(world2, 8, 8)
	var worker2 := world2.system.workers[0]
	world2.system.plan_jobs()
	worker2.try_claim(world2.system.board, world2.service)
	_walk(worker2, world2)
	var heard2: Array[bool] = []
	worker2.route_changed.connect(func() -> void: heard2.append(worker2.route.is_empty()))
	for cell in world2.service.border_cells(world2.store):
		world2.state.add_building(_wall_def(), cell)
	_check(worker2.state == Worker.State.IDLE and heard2.has(true), "released while carrying: an empty route is announced")


## Finding 2: a building can't be placed on a tile a worker is standing on.
func _test_no_building_on_a_worker() -> void:
	var world := _make_world()
	StateFactory.add_virtual_warehouse(world.state, {_wood: 999})
	_add_house(world, 14, 2)
	var worker := world.system.workers[0]
	var stand := Vector2i(10, 12)   # not an entrance tile, which would be refused for another reason
	worker.tile = stand
	_check(not world.state.can_place(_house, stand), "can't place a 1x1 building on the worker's tile")
	_check(not world.state.execute(PlaceBuildingCommand.new(_house, stand)), "PlaceBuildingCommand is refused there too")
	var overlapping := stand - Vector2i(1, 0)
	_check(not world.state.can_place(_cutter, overlapping), "can't place a 2x2 building that covers the worker's tile with one of its tiles")
	worker.tile = Vector2i(0, 12)   # the worker walks away
	_check(world.state.can_place(_house, stand), "the same tile is fine once the worker has left")
	_check(world.state.can_place(_house, Vector2i(0, 12)) == false, "...and now the new tile is the blocked one")


## Finding 3: of two stores, the one that is cheaper to WALK to gets the wood, even if the other is closer on the map.
func _test_target_store_is_chosen_by_walking_cost() -> void:
	var map := MapData.new(30, 14)
	for y in range(0, 13):
		map.set_tile(5, y, MapData.Tile.STONE)   # a wall with a gap only at y = 13
	var state := GameState.new(map)
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 4))
	cutter.storage.add_produced(_wood, 10)
	var behind_wall := state.add_building(_storehouse, Vector2i(7, 4))   # 5 tiles away, behind the wall
	var open_store := state.add_building(_storehouse, Vector2i(2, 10))   # 6 tiles away, open ground
	system.plan_jobs()
	var jobs := system.board.open_jobs()
	_check(jobs.size() == 1 and jobs[0].target == open_store, "the store that is cheaper to walk to wins, not the one nearer on the map")
	_check(behind_wall.storage.free_space(_wood) == 200, "nothing was promised at the store behind the wall")


func _test_unreachable_stores_are_never_chosen() -> void:
	var world := _make_world()
	for cell in world.service.border_cells(world.store):
		world.state.add_building(_wall_def(), cell)
	world.system.plan_jobs()
	_check(world.system.board.open_jobs().is_empty(), "the only store is walled in: no job is posted")
	_check(world.cutter.storage.available_to_take(_wood) == 20, "and the woodcutter's wood stays unpromised")


func _test_open_job_is_cancelled_when_target_unreachable() -> void:
	var world := _make_world()
	world.system.plan_jobs()
	_check(world.system.board.open_jobs().size() == 2, "two open jobs to start with")
	for cell in world.service.border_cells(world.store):
		world.state.add_building(_wall_def(), cell)
	_check(world.system.board.open_jobs().is_empty(), "the target got walled in: the open jobs are removed from the board")
	_check(world.cutter.storage.available_to_take(_wood) == 20, "the promised wood is given back")
	_check(world.store.storage.free_space(_wood) == 200, "the promised room is given back")


func _test_claimed_jobs_are_cancelled_when_target_unreachable() -> void:
	# Claimed, still walking to the pickup.
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	for cell in world.service.border_cells(world.store):
		world.state.add_building(_wall_def(), cell)
	_check(worker.state == Worker.State.IDLE and worker.job == null, "walking to the pickup, target walled in: the worker goes idle")
	_check(world.system.board.open_jobs().is_empty() and world.system.board.claimed_jobs().is_empty(), "no jobs are left on the board")
	_check(world.cutter.storage.available_to_take(_wood) == 20 and world.store.storage.free_space(_wood) == 200, "both promises were given back")
	# Already carrying.
	var world2 := _make_world()
	_add_house(world2, 8, 8)
	var worker2 := world2.system.workers[0]
	world2.system.plan_jobs()
	worker2.try_claim(world2.system.board, world2.service)
	_walk(worker2, world2)
	for cell in world2.service.border_cells(world2.store):
		world2.state.add_building(_wall_def(), cell)
	_check(worker2.state == Worker.State.IDLE and worker2.carried_amount == 0, "carrying, target walled in: the worker drops the job")
	_check(world2.cutter.storage.get_amount(_wood) == 20 and world2.cutter.storage.available_to_take(_wood) == 20, "the wood is back at the woodcutter, and free to use again")
	_check(world2.system.board.open_jobs().is_empty() and world2.store.storage.free_space(_wood) == 200, "the job is gone and the room promise is given back")


func _test_state_text() -> void:
	var world := _make_world()
	_add_house(world, 8, 8)
	var worker := world.system.workers[0]
	_check(WorkerText.state_text(worker) == "Idle", "label text while idle")
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	_check(WorkerText.state_text(worker) == "To pickup", "label text on the way to the pickup")
	_walk(worker, world)
	_check(WorkerText.state_text(worker) == "Carrying 10 wood", "label text while carrying")


## A cheap 1x1 building to wall things in with.
func _wall_def() -> BuildingDef:
	var wall := BuildingDef.new()
	wall.id = &"wall"
	return wall


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
