extends SceneTree
## Evenings and sleep: work hours, going home at night and coming back, the tavern (seats),
## slower hunger while asleep, the day work boost, finishing a delivery first, homeless
## settlers, demolished houses and loading at night.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_daily_routine.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _tavern: BuildingDef = load("res://data/buildings/tavern.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")
var _routine_def: DailyRoutineDef = load("res://data/daily_routine.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_phases()
	_test_home_at_night_and_back()
	_test_tavern_evening()
	_test_tavern_seats()
	_test_sleep_hunger_and_day_boost()
	_test_delivers_before_stopping()
	_test_homeless_and_demolished_house()
	_test_no_routine_works_all_night()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem


func _make_world(routine: DailyRoutineDef) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.state.clock = GameClock.new(_clock_def)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.system.set_hunger_def(_hunger)
	world.system.set_routine_def(routine)
	return world


## A copy of the routine with a fixed tavern chance.
func _routine(tavern_chance: float) -> DailyRoutineDef:
	var def: DailyRoutineDef = _routine_def.duplicate()
	def.tavern_chance = tavern_chance
	def.free_time = null   # pastimes have their own test (test_free_time)
	return def


func _at_hour(world: World, hour: int) -> void:
	world.state.clock.total_hours = float(hour)


func _spawn(world: World, cell: Vector2i) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, cell)
	worker.traits.clear()
	return worker


func _run(world: World, seconds: float) -> void:
	for i in int(seconds / 0.05):
		world.system.tick(0.05)
		world.system.move_workers(0.05)


func _test_phases() -> void:
	var world := _make_world(_routine_def)
	var expected := {5: DailyRoutine.Phase.NIGHT, 6: DailyRoutine.Phase.WORK, 19: DailyRoutine.Phase.WORK,
			20: DailyRoutine.Phase.EVENING, 22: DailyRoutine.Phase.NIGHT, 0: DailyRoutine.Phase.NIGHT}
	for hour in expected:
		_at_hour(world, hour)
		_check(world.system.routine.phase() == expected[hour], "phase at %d:00" % hour)


func _test_home_at_night_and_back() -> void:
	var world := _make_world(_routine(0.0))
	var house := world.state.add_building(_house, Vector2i(3, 3))
	var hut := world.state.add_building(_woodcutter, Vector2i(15, 8))
	var worker := _spawn(world, Vector2i(8, 8))
	worker.home = house
	_at_hour(world, 10)
	world.state.assign_worker(worker, hut)
	_run(world, 20.0)
	_check(worker.workplace == hut and not worker.task is HomeTask, "works by day")
	_at_hour(world, 23)
	_run(world, 30.0)
	_check(worker.state == Worker.State.AT_HOME and worker.tile == house.entrance_cell(), "home at night")
	_check(worker.is_asleep() and worker.is_indoors(), "asleep and out of sight")
	_check(world.system.workers_inside(hut).is_empty(), "nobody works at night")
	_at_hour(world, 7)
	_run(world, 1.0)
	_check(not worker.task is HomeTask and worker.workplace == hut, "goes back to work in the morning")


func _test_tavern_evening() -> void:
	var world := _make_world(_routine(1.0))
	var house := world.state.add_building(_house, Vector2i(3, 3))
	var tavern := world.state.add_building(_tavern, Vector2i(10, 3))
	var worker := _spawn(world, Vector2i(8, 8))
	worker.home = house
	var visits: Array[Worker] = []
	world.system.routine.tavern_visited.connect(func(who: Worker, _at: PlacedBuilding) -> void: visits.append(who))
	_at_hour(world, 20)
	_run(world, 20.0)
	_check(worker.state == Worker.State.AT_TAVERN and worker.is_indoors(), "sits in the tavern")
	_check(world.system.tavern_guests(tavern) == [worker] and visits == [worker], "counted as a guest once")
	_at_hour(world, 22)
	_run(world, 20.0)
	_check(worker.state == Worker.State.AT_HOME and world.system.tavern_guests(tavern).is_empty(), "leaves for bed")


func _test_tavern_seats() -> void:
	var world := _make_world(_routine(1.0))
	var small: BuildingDef = _tavern.duplicate()
	small.seats = 2
	var tavern := world.state.add_building(small, Vector2i(10, 3))
	for i in 4:
		_spawn(world, Vector2i(4 + i, 10))
	_at_hour(world, 20)
	_run(world, 20.0)
	_check(world.system.tavern_guests(tavern).size() == 2, "only as many guests as seats")


func _test_sleep_hunger_and_day_boost() -> void:
	var world := _make_world(_routine(0.0))
	var house := world.state.add_building(_house, Vector2i(3, 3))
	var worker := _spawn(world, house.entrance_cell())
	worker.home = house
	_check(is_equal_approx(worker.work_speed_multiplier(), _routine_def.day_work_multiplier), "day boost")
	_at_hour(world, 23)
	_run(world, 2.0)
	var hunger := HungerSystem.new(_hunger, 10.0)
	var before := worker.hunger
	hunger.tick(world.system.workers, 10.0)   # one game hour
	_check(is_equal_approx(before - worker.hunger, _hunger.loss_per_game_hour * _routine_def.sleep_hunger_multiplier),
			"hunger is slower asleep")


func _test_delivers_before_stopping() -> void:
	var world := _make_world(_routine(0.0))
	var store := world.state.add_building(_storehouse, Vector2i(20, 3))
	var pile_type: BuildingDef = load("res://data/buildings/pile.tres")
	world.state.add_pile(pile_type, Vector2i(3, 10), 0, {_wood: 10})
	var worker := _spawn(world, Vector2i(8, 10))
	_at_hour(world, 19)
	world.system.plan_jobs()
	_run(world, 1.0)
	_check(worker.job != null, "took the haul")
	_at_hour(world, 20)
	_run(world, 40.0)
	_check(store.storage.get_amount(_wood) == 10 and worker.carried_amount == 0, "delivered first")
	_check(worker.task is HomeTask, "then stopped for the day")


func _test_homeless_and_demolished_house() -> void:
	var world := _make_world(_routine(0.0))
	var store := world.state.add_building(_storehouse, Vector2i(20, 3))
	var worker := _spawn(world, Vector2i(8, 10))
	_at_hour(world, 23)
	_run(world, 20.0)
	_check(worker.tile == store.entrance_cell() and not worker.is_indoors(), "homeless sleeps by the storehouse")
	var house := world.state.add_building(_house, Vector2i(3, 3))
	worker.home = house
	worker.drop_task()
	_run(world, 20.0)
	_check(worker.is_indoors(), "sleeps in the house")
	world.state.remove_building(house)
	_check(not worker.is_indoors() and worker.task is HomeTask, "demolished house: looks elsewhere")


func _test_no_routine_works_all_night() -> void:
	var world := _make_world(null)
	var worker := _spawn(world, Vector2i(8, 8))
	_at_hour(world, 23)
	_run(world, 2.0)
	_check(worker.task == null and is_equal_approx(worker.work_speed_multiplier(), 1.0), "no routine, no sleep")


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAILED: " + what)
