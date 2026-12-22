extends SceneTree
## Helping priorities (WorkPriorities): the defaults and their order, what a free settler does
## first, switching work off, the command, pausing's plug-in (has_own_work) and saving.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_work_priorities.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _cutter: BuildingDef = StateFactory.timed_producer(load("res://data/buildings/woodcutter.tres"))
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


## A settler whose workplace has nothing for them, like a paused one.
class StoppedWorker:
	extends Worker

	func has_own_work() -> bool:
		return false


## A 30x14 grass map with a woodcutter holding 20 wood, a storehouse and one marked tree.
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var cutter: PlacedBuilding
	var worker: Worker


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_values()
	_test_default_hauls_before_clearing()
	_test_clearing_first()
	_test_all_off()
	_test_command()
	_test_stopped_workplace()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> World:
	var world := World.new()
	var map := MapData.new(30, 14)
	map.set_tile(12, 11, MapData.Tile.TREE)
	world.state = GameState.new(map)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.cutter = world.state.add_building(_cutter, Vector2i(2, 2))
	world.state.add_building(_storehouse, Vector2i(20, 8))
	world.cutter.storage.add_produced(_wood, 20)
	world.state.execute(MarkClearingCommand.new(Rect2i(12, 11, 1, 1)))
	world.worker = world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	world.system.plan_jobs()
	return world


func _help(world: World, worker: Worker) -> bool:
	return worker.try_help(world.system.board, world.service, world.system.workplaces.clearing)


func _test_values() -> void:
	var priorities := WorkPriorities.new()
	_check(priorities.level_of(WorkPriorities.Kind.BUILD) == 2 and priorities.level_of(WorkPriorities.Kind.CLEAR) == 3,
			"the defaults come from data/work_priorities.tres")
	_check(priorities.groups() == [[WorkPriorities.Kind.BUILD, WorkPriorities.Kind.HAUL], [WorkPriorities.Kind.CLEAR]],
			"build and haul are tried together, then clearing")
	var seen: Array[int] = []
	for i in 4:
		seen.append(priorities.next_level(WorkPriorities.Kind.HAUL))
		priorities.set_level(WorkPriorities.Kind.HAUL, seen[-1])
	_check(seen == [3, 0, 1, 2], "a click goes 3, off, 1, 2 (%s)" % str(seen))


func _test_default_hauls_before_clearing() -> void:
	var world := _make_world()
	_check(_help(world, world.worker) and world.worker.task is HaulTask, "by default hauling comes first")


func _test_clearing_first() -> void:
	var world := _make_world()
	world.worker.set_priority(WorkPriorities.Kind.CLEAR, 1)
	_check(_help(world, world.worker) and world.worker.task is ClearTileTask, "Clear 1 clears before hauling")


func _test_all_off() -> void:
	var world := _make_world()
	for kind: int in WorkPriorities.Kind.values():
		world.worker.set_priority(kind as WorkPriorities.Kind, WorkPriorities.OFF)
	world.system.tick(2.0)
	_check(world.worker.task == null, "with everything off the settler stays idle")
	world.worker.set_priority(WorkPriorities.Kind.CLEAR, 2)
	world.system.tick(2.0)
	_check(world.worker.task is ClearTileTask, "Haul off, Clear on: it clears and never hauls")


func _test_command() -> void:
	var world := _make_world()
	var haul := WorkPriorities.Kind.HAUL
	_check(world.state.execute(SetWorkPriorityCommand.new(world.worker, haul, 1)) and world.worker.priorities.level_of(haul) == 1,
			"the command sets a priority")
	_check(not world.state.execute(SetWorkPriorityCommand.new(world.worker, haul, 4)), "a level above the highest is refused")
	world.worker.age = 5
	_check(not world.state.execute(SetWorkPriorityCommand.new(world.worker, haul, 2)), "children have no priorities")


func _test_stopped_workplace() -> void:
	var world := _make_world()
	var worker := StoppedWorker.new(_unit, null, Vector2i(10, 10))
	world.system.workers.append(worker)
	worker.use_service(world.service)
	world.state.execute(AssignWorkerCommand.new(worker, world.cutter))
	_check(worker.task is GoToWorkTask, "(setup) assigned, it walks to work")
	_check(_help(world, worker) and worker.task is HaulTask, "with no work of its own it helps haul")
	var usual := _make_world()
	usual.state.execute(AssignWorkerCommand.new(usual.worker, usual.cutter))
	_check(not _help(usual, usual.worker), "with work of its own it doesn't help")


func _test_save() -> void:
	var world := _make_world()
	world.worker.set_priority(WorkPriorities.Kind.BUILD, WorkPriorities.OFF)
	world.worker.set_priority(WorkPriorities.Kind.CLEAR, 1)
	var written: Array = SaveWorkerSerializer.write_workers(world.system, world.state)
	var loaded := WorkPriorities.new()
	loaded.load_dictionary(JSON.parse_string(JSON.stringify(written[0]["priorities"])))
	_check(loaded.to_dictionary() == {"build": 0, "haul": 2, "clear": 1}, "priorities are written and read back")
	var old := WorkPriorities.new()
	old.load_dictionary({})
	_check(old.to_dictionary() == {"build": 2, "haul": 2, "clear": 3}, "an older save gets the defaults")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
