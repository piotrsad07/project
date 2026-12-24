extends SceneTree
## Free time: kitchen gardens (spot, tending, harvest, building over them), pastimes in the
## evening and on a day of rest, gatherings, tales by the winter fire and saving.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_free_time.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _turnip: ResourceDef = load("res://data/resources/turnip.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")
var _routine_def: DailyRoutineDef = load("res://data/daily_routine.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var house: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_garden_spot_and_prune()
	_test_tend_and_harvest()
	_test_pastimes()
	_test_rest_day()
	_test_gathering_and_tale()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A house at (10, 8) with one grown-up; no tavern, every evening roll ends in a pastime.
func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.state.clock = GameClock.new(_clock_def)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	var routine: DailyRoutineDef = _routine_def.duplicate()
	routine.tavern_chance = 0.0
	routine.free_time = _routine_def.free_time.duplicate()
	routine.free_time.pastime_chance = 1.0
	world.system.set_routine_def(routine)
	world.house = world.state.add_building(_house, Vector2i(10, 8))
	return world


func _spawn(world: World, cell: Vector2i, age: int = 25) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, cell)
	worker.traits.clear()
	worker.skills.passions.clear()
	worker.age = age
	worker.home = world.house
	return worker


func _at(world: World, day: int, hour: int) -> void:
	world.state.clock.total_hours = float((day - 1) * 24 + hour)


func _run(world: World, seconds: float) -> void:
	for i in int(seconds / 0.05):
		world.system.tick(0.05)
		world.system.move_workers(0.05)


## The first day of the season with this id.
func _day_in(world: World, season_id: StringName) -> int:
	for day in range(1, 100):
		_at(world, day, 10)
		if world.state.clock.season().id == season_id:
			return day
	return 1


func _test_garden_spot_and_prune() -> void:
	var world := _make_world()
	var free := world.state.free_time
	var spot: Vector2i = free.spot_for(world.house)
	var cells := world.house.cells()
	_check(not cells.has(spot) and spot != world.house.entrance_cell(), "the garden is outside the house")
	_check(spot.y < cells[0].y, "the garden is behind the house (door faces south)")
	free.tend(world.house, 1, FreeTimeState.FLOWERS)
	_check(free.garden_of(world.house)["cell"] == spot, "tending makes the garden")
	_check(world.state.is_tile_buildable(spot), "the garden blocks nothing")
	world.state.add_building(_storehouse, spot)
	_check(free.garden_of(world.house).is_empty(), "building over a garden removes it")
	var other: Variant = free.spot_for(world.house)
	_check(other != null and other != spot, "a house with a taken back gets a side spot")
	free.tend(world.house, 2, FreeTimeState.FLOWERS)
	world.state.remove_building(world.house)
	_check(free.gardens.is_empty(), "the garden goes with the house")


func _test_tend_and_harvest() -> void:
	var world := _make_world()
	var free := world.state.free_time
	var store := world.state.add_building(_storehouse, Vector2i(3, 14))
	free.tend(world.house, 1, FreeTimeState.FLOWERS)
	free.tend(world.house, 1, FreeTimeState.FLOWERS)
	_check(free.garden_of(world.house)["tended"] == 1, "one day counts once")
	for day in [2, 3, 4]:
		free.tend(world.house, day, FreeTimeState.FLOWERS)
	var autumn := _day_in(world, &"autumn")
	world.state.clock.day_changed.emit(autumn)
	_check(store.storage.get_amount(_turnip) == 4, "a tended garden gives 4 turnips in autumn")
	for day in [5, 6, 7, 8]:
		free.tend(world.house, day, FreeTimeState.FLOWERS)
	world.state.clock.day_changed.emit(autumn)
	_check(store.storage.get_amount(_turnip) == 4, "only once a year")


func _test_pastimes() -> void:
	var world := _make_world()
	var worker := _spawn(world, Vector2i(10, 12))
	var child := _spawn(world, Vector2i(11, 12), 5)
	_at(world, 1, 20)
	_run(world, 8.0)
	_check(worker.task is PastimeTask and worker.state == Worker.State.PASTIME, "a grown-up has a pastime")
	_check(child.task is HomeTask, "a child goes home")
	_at(world, 1, 22)
	_run(world, 8.0)
	_check(worker.task is HomeTask, "at night it is home to bed")


func _test_rest_day() -> void:
	var world := _make_world()
	var worker := _spawn(world, Vector2i(10, 12))
	world.state.rules = load("res://data/game_rules.tres")
	world.state.life.charter.append(&"rest_day")
	_at(world, 7, 3)
	_run(world, 8.0)
	_check(worker.task is HomeTask, "a day of rest starts in bed")
	_at(world, 7, 10)
	_run(world, 8.0)
	_check(worker.task is PastimeTask, "then comes a pastime, in working hours")
	_at(world, 8, 10)
	_run(world, 1.0)
	_check(not worker.task is PastimeTask, "the next day it is work again")


func _test_gathering_and_tale() -> void:
	var world := _make_world()
	var teller := _spawn(world, Vector2i(10, 12), 45)
	var child := _spawn(world, Vector2i(11, 12), 6)
	world.system.routine.free_time.def.story_passion_chance = 1.0
	var winter := _day_in(world, &"winter")
	_at(world, winter, 19)
	_check(not world.system.routine.call_gathering(EveningGathering.new(world.house)), "no gathering by day")
	_at(world, winter, 20)
	_run(world, 8.0)
	_check(teller.task is GatheringTask and teller.task.label() == "Telling a tale", "the oldest tells a tale")
	_check(child.task is GatheringTask and child.task.label() == "Listening to a tale", "the child listens")
	_check(child.skills.passions.size() == 1, "the child catches a passion")
	_check(world.state.chronicle.entries.any(func(e: ChronicleEntry) -> bool: return e.kind == &"story"),
			"the chronicle says so")
	var wedding := EveningGathering.new(world.house, "At a wedding")
	_check(world.system.routine.call_gathering(wedding), "a gathering can be called")
	_run(world, 8.0)
	_check(child.task.label() == "At a wedding", "and it replaces the tale")
	_at(world, winter, 22)
	_run(world, 8.0)
	_check(world.system.routine.gathering == null and child.task is HomeTask, "it ends with the evening")


func _test_save() -> void:
	var world := _make_world()
	var free := world.state.free_time
	free.tend(world.house, 3, FreeTimeState.HERBS)
	free.last_story_day = 9
	free.inspired.append(4)
	var copy := FreeTimeState.new(world.state)
	copy.read(JSON.parse_string(JSON.stringify(free.to_dictionary())))
	_check(copy.gardens == free.gardens and copy.last_story_day == 9 and copy.inspired == free.inspired,
			"free time survives saving")
	copy.read({})
	_check(copy.gardens.is_empty(), "an older save has none")


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAILED: ", what)
