extends SceneTree
## Storehouse haulers: a storehouse has 2 hauler slots; workers assigned there only take haul
## jobs (never BUILD jobs) and carry 3x as much with a cart, taking several loads of the same
## goods at once (JobBoard tops the job up). Unassigned workers still carry one load.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_haulers.gd

const STEP := 0.05

var _failures: int = 0
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _pile: BuildingDef = load("res://data/buildings/pile.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _hauler: ProfessionDef = load("res://data/professions/hauler.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_definitions()
	_test_carry_capacity()
	_test_board_tops_up()
	_test_cart_hauler_carries_three_loads()
	_test_cart_hauler_never_builds()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var store: PlacedBuilding


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.store = world.state.add_building(_storehouse, Vector2i(2, 2))
	return world


func _cart_hauler(world: World) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, world.store.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, world.store))
	return worker


func _run(world: World, done: Callable, seconds: float, each_step: Callable = Callable()) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		world.system.tick(STEP)
		world.system.move_workers(STEP)
		passed += STEP
		if each_step.is_valid():
			each_step.call()
	return passed


func _test_definitions() -> void:
	_check(_storehouse.worker_slots == 2 and _storehouse.required_profession == _hauler, "a storehouse has 2 hauler slots")
	_check(_storehouse.work is HaulJobsWork, "its workers haul")
	_check(is_equal_approx(_storehouse.carry_multiplier, 3.0), "with a cart they carry 3x (data/buildings/storehouse.tres)")


func _test_carry_capacity() -> void:
	var world := _make_world()
	var free := world.system.spawn_worker_at(_unit, Vector2i(20, 10))
	var carter := _cart_hauler(world)
	_check(free.carry_capacity() == _unit.carry_capacity, "an unassigned worker carries %d" % _unit.carry_capacity)
	_check(carter.carry_capacity() == _unit.carry_capacity * 3, "a storehouse hauler carries %d" % carter.carry_capacity())


func _test_board_tops_up() -> void:
	var world := _make_world()
	var source := world.state.add_building(_storehouse, Vector2i(14, 2))
	source.storage.deposit(_wood, 30)
	var board := JobBoard.new()
	for i in 3:
		board.post_haul(source, world.store, _wood, 10)
	var claimer := RefCounted.new()
	var job := board.claim_nearest(claimer, Vector2i(10, 10), world.service, 25)
	_check(job != null and job.amount == 25, "claiming with room for 25 takes 25 from three jobs of 10 (%d)" % (job.amount if job else -1))
	_check(board.open_jobs().size() == 1 and board.open_jobs()[0].amount == 5, "one job with the last 5 stays open")
	_check(source.storage.available_to_take(_wood) == 5, "25 wood at the source is promised")
	var small := board.claim_nearest(claimer, Vector2i(10, 10), world.service, 10)
	_check(small != null and small.amount == 5, "an ordinary claim takes the rest without topping up")


func _test_cart_hauler_carries_three_loads() -> void:
	var world := _make_world()
	var carter := _cart_hauler(world)
	world.state.add_pile(_pile, Vector2i(14, 10), 0, {_wood: 30})
	var most := [0]
	_run(world, func() -> bool: return world.store.storage.get_amount(_wood) >= 30, 60.0,
			func() -> void: most[0] = maxi(most[0], carter.carried_amount))
	_check(most[0] == 30, "the storehouse hauler carried all 30 wood in one trip (most at once: %d)" % most[0])
	_check(world.store.storage.get_amount(_wood) == 30, "and the wood is in the storehouse")
	_run(world, func() -> bool: return carter.state == Worker.State.AT_WORKPLACE, 30.0)
	_check(carter.state == Worker.State.AT_WORKPLACE, "then it goes back inside")


func _test_cart_hauler_never_builds() -> void:
	var world := _make_world()
	var carter := _cart_hauler(world)
	var site := world.state.add_construction_site(_house, Vector2i(14, 10))
	for resource in _house.cost:
		site.storage.deposit(resource, _house.cost[resource])
	_run(world, func() -> bool: return false, 3.0)
	_check(world.system.board.open_jobs().any(func(job: Job) -> bool: return job.type == Job.Type.BUILD), "(setup) a BUILD job is posted")
	_check(world.state.workplace_of(carter) == world.store and carter.building_site() == null, "a storehouse hauler leaves a BUILD job alone")
	_check(world.store.status == "Nothing to haul", "and says there is nothing to haul (\"%s\")" % world.store.status)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
