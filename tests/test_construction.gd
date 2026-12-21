extends SceneTree
## Checks construction sites in the rules (no scene): placing makes a site without paying,
## its materials are reserved, workers deliver them, a builder finishes it after its build
## time, demolishing a site refunds what was delivered and cancels its jobs, and a site
## never acts as a warehouse, producer or house.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_construction.gd

const STEP := 0.1

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _worker: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_placing_creates_a_site_without_paying()
	_test_materials_are_reserved()
	_test_deliveries_fill_the_site()
	_test_completion_after_build_time()
	_test_demolished_site_refunds_and_cancels_jobs()
	_test_site_is_not_a_warehouse()
	_test_site_does_not_produce_or_spawn()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x14 grass map with a storehouse (x 2-3, y 2-3) holding the given wood and stone.
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var store: PlacedBuilding


func _make_world(wood: int, stone: int = 0) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 14))
	world.state.rules = (load("res://data/game_rules.tres") as GameRulesDef).duplicate()
	world.state.rules.homeless_work_multiplier = 1.0   # exact build times (the penalty is tested in test_population)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.store = world.state.add_building(_storehouse, Vector2i(2, 2))
	world.store.storage.deposit(_wood, wood)
	world.store.storage.deposit(_stone, stone)
	return world


func _place(world: World, type: BuildingDef, cell: Vector2i) -> PlacedBuilding:
	var command := PlaceBuildingCommand.new(type, cell)
	if not world.state.execute(command):
		return null
	return command.site


## Moves time on by one step. Workers walk instantly: a worker with a route is put on its
## last tile and told it has arrived.
func _step(world: World) -> void:
	world.system.tick(STEP)
	for worker in world.system.workers:
		if worker.state != Worker.State.IDLE and worker.state != Worker.State.WORKING and not worker.route.is_empty():
			worker.tile = worker.route[-1]
			worker.on_route_finished(world.system.board, world.service)


## Steps until the condition is true or `max_seconds` pass. Returns the seconds it took (-1 if never).
func _run_until(world: World, condition: Callable, max_seconds: float) -> float:
	var seconds := 0.0
	while seconds < max_seconds:
		if condition.call():
			return seconds
		_step(world)
		seconds += STEP
	return -1.0


func _test_placing_creates_a_site_without_paying() -> void:
	var world := _make_world(100)
	var site := _place(world, _house, Vector2i(12, 5))
	_check(site != null and site.is_under_construction(), "placing a house creates a construction site")
	_check(world.state.building_at(Vector2i(12, 5)) == site, "the site stands on its tile")
	_check(not world.state.can_place(_house, Vector2i(12, 5)), "it blocks its tile like a building")
	_check(not world.service.is_walkable(Vector2i(12, 5)), "and workers can't walk through it")
	_check(world.store.storage.get_amount(_wood) == 100, "nothing is paid at once: the storehouse still holds 100 wood")
	_check(site.storage.is_empty(), "the site holds no materials yet")


func _test_materials_are_reserved() -> void:
	var world := _make_world(50)
	var changes: Array[int] = []
	world.state.stockpile.changed.connect(func() -> void: changes.append(1))
	_place(world, _house, Vector2i(12, 5))
	_check(world.state.stockpile.total(_wood) == 20, "the house's 30 wood are reserved: 20 of 50 wood are left to spend")
	_check(not changes.is_empty(), "the resource bar is told")
	_check(_place(world, _house, Vector2i(14, 5)) == null, "a second house (30 wood) is refused: only 20 are free")
	_check(not world.state.stockpile.spend({_wood: 21}), "the reserved wood can't be spent on anything else")
	_check(world.state.stockpile.spend({_wood: 20}) and world.store.storage.get_amount(_wood) == 30, "the free 20 can, and the reserved 30 stay in the storehouse")


func _test_deliveries_fill_the_site() -> void:
	var world := _make_world(100)
	world.system.spawn_worker_at(_worker, Vector2i(8, 8))
	var site := _place(world, _house, Vector2i(12, 5))
	world.system.plan_jobs()
	var to_site := world.system.board.open_jobs().filter(func(job: Job) -> bool: return job.target == site)
	_check(not to_site.is_empty() and (to_site[0] as Job).source == world.store and (to_site[0] as Job).resource == _wood,
			"the site posts haul jobs that bring wood from the storehouse")
	var took := _run_until(world, func() -> bool: return site.construction.has_all_materials(), 120.0)
	_check(took >= 0.0, "workers deliver all the materials (%.1f s)" % took)
	_check(site.storage.get_amount(_wood) == 30, "the site holds its 30 wood")
	_check(world.store.storage.get_amount(_wood) == 70, "which came out of the storehouse")
	_check(world.state.stockpile.total(_wood) == 70, "and were counted out only once (70 left to spend)")
	_check(site.is_under_construction(), "it is still a site: a builder has to work on it first")


func _test_completion_after_build_time() -> void:
	var world := _make_world(100)
	world.system.spawn_worker_at(_worker, Vector2i(8, 8))
	var site := _place(world, _house, Vector2i(12, 5))
	_run_until(world, func() -> bool: return site.construction.has_all_materials(), 120.0)
	var builder_started := _run_until(world, func() -> bool: return world.system.workers[0].is_building(), 10.0)
	_check(builder_started >= 0.0, "a worker starts building once the materials are in")
	_check(world.system.workers[0].state_text() == "Building", "its label says Building")
	var build_time := _house.build_time_seconds
	_run_until(world, func() -> bool: return not site.is_under_construction(), build_time - 1.0)
	_check(site.is_under_construction(), "the house is not finished one second before its build time (%.0f s)" % build_time)
	var finished := []
	world.state.construction_finished.connect(func(building: PlacedBuilding, _site: ConstructionSite) -> void: finished.append(building))
	var more := _run_until(world, func() -> bool: return not site.is_under_construction(), 2.0)
	_check(more >= 0.0 and finished == [site], "it is finished at its build time and construction_finished is sent")
	_check(site.storage.is_empty() and site.storage.capacity_of(_wood) == 0, "the materials were used up; it has its real storage")
	_check(world.system.workers_of(site).size() == 1 and world.system.workers.size() == 1, "the finished house takes in the homeless builder and spawns nobody")
	_check(world.system.workers[0].state == Worker.State.IDLE, "the builder is free again")
	_check(world.state.stockpile.total(_wood) == 70, "the stock is 70 wood: the house cost 30 in the end")


func _test_demolished_site_refunds_and_cancels_jobs() -> void:
	var world := _make_world(100)
	# A second, empty storehouse right next to the site: the nearest warehouse.
	var near := world.state.add_building(_storehouse, Vector2i(20, 2))
	var worker := world.system.spawn_worker_at(_worker, Vector2i(8, 8))
	var site := _place(world, _house, Vector2i(22, 6))
	_run_until(world, func() -> bool: return site.storage.get_amount(_wood) >= 10, 60.0)
	var delivered := site.storage.get_amount(_wood)
	_check(delivered > 0 and delivered < 30, "(setup) some wood was delivered: %d" % delivered)
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	var jobs_before := _jobs_at(world, site)
	_check(jobs_before > 0, "(setup) the site still has jobs: %d" % jobs_before)
	var command := DemolishBuildingCommand.new(site.grid_position)
	_check(world.state.execute(command), "a construction site can be demolished")
	_check(_jobs_at(world, site) == 0, "all its jobs are cancelled")
	_check(worker.state == Worker.State.IDLE and worker.job == null, "the worker on its job is released")
	_check(command.refund.get(_wood, 0) == delivered, "100%% of the delivered wood is refunded (%d)" % delivered)
	_check(near.storage.get_amount(_wood) == delivered, "into the nearest storehouse")
	_check(world.state.stockpile.total(_wood) == 100, "and nothing is reserved any more: all 100 wood are spendable again")
	_check(world.state.building_at(Vector2i(22, 6)) == null and command.pile == null, "the tile is free and no pile was needed")


func _test_site_is_not_a_warehouse() -> void:
	var world := _make_world(150, 60)
	var cutter := world.state.add_building(_cutter, Vector2i(14, 2))
	cutter.storage.add_produced(_wood, 20)
	var site := _place(world, _storehouse, Vector2i(20, 8))
	_check(site != null and not site.is_warehouse(), "a storehouse site is not a warehouse yet")
	_check(not world.state.stockpile.warehouses().has(site), "the stockpile doesn't count it as one")
	world.system.plan_jobs()
	var wrong := world.system.board.open_jobs().filter(func(job: Job) -> bool:
		return job.target == site and job.source == cutter)
	_check(wrong.is_empty(), "a woodcutter never sends its goods to the site")
	var into_store := world.system.board.open_jobs().filter(func(job: Job) -> bool:
		return job.source == cutter and job.target == world.store)
	_check(not into_store.is_empty(), "they go to the finished storehouse instead")
	var leftover := world.state.stockpile.add({_stone: 5})
	_check(leftover.is_empty() and site.storage.get_amount(_stone) == 0, "added goods never land in the site")
	var food: ResourceDef = load("res://data/resources/food.tres")
	_check(site.storage.capacity_of(food) == 0, "the site has room only for its own materials")


func _test_site_does_not_produce_or_spawn() -> void:
	var world := _make_world(200)
	var cutter_site := _place(world, _cutter, Vector2i(14, 2))
	var house_site := _place(world, _house, Vector2i(20, 5))
	for i in 300:
		world.system.tick(STEP)   # 30 s: a woodcutter makes 5 wood every 10 s
	_check(cutter_site.storage.get_amount(_wood) == 0, "an unfinished woodcutter produces nothing")
	_check(world.system.workers_of(house_site).is_empty(), "an unfinished house spawns no worker")
	_check(world.system.board.open_jobs().all(func(job: Job) -> bool: return job.type == Job.Type.HAUL and job.source == world.store),
			"the only jobs are deliveries from the storehouse (no worker has taken them)")


func _jobs_at(world: World, building: PlacedBuilding) -> int:
	var count := 0
	for job in world.system.board.open_jobs() + world.system.board.claimed_jobs():
		if job.source == building or job.target == building:
			count += 1
	return count


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)
