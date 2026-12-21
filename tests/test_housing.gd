extends SceneTree
## Houses have beds and nobody spawns: homeless settlers move into free beds of finished houses
## (adults into adult beds, children into child beds), a demolished house makes its residents
## homeless again, children do no jobs, and the starting settlers are 2 men and 2 women.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_housing.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_no_spawn_and_moving_in()
	_test_children_use_child_beds()
	_test_site_is_not_a_home()
	_test_demolished_house()
	_test_children_do_no_jobs()
	_test_start_gender()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	return world


func _spawn(world: World, count: int, age: int = 20) -> Array[Worker]:
	var result: Array[Worker] = []
	for i in count:
		var worker := world.system.spawn_worker_at(_unit, Vector2i(2 + i, 16))
		worker.age = age
		result.append(worker)
	return result


func _residents(world: World, house: PlacedBuilding) -> int:
	return world.system.workers_of(house).size()


func _test_no_spawn_and_moving_in() -> void:
	var world := _make_world()
	var adults := _spawn(world, 4)
	var house := world.state.add_building(_house, Vector2i(8, 4))
	_check(world.system.workers.size() == 4, "a new house spawns nobody")
	_check(_residents(world, house) == 2, "2 adults move in (2 adult beds)")
	_check(adults.filter(func(w: Worker) -> bool: return w.home == null).size() == 2, "the other 2 stay homeless")
	var second := world.state.add_building(_house, Vector2i(14, 4))
	_check(_residents(world, second) == 2 and adults.all(func(w: Worker) -> bool: return w.home != null), "a second house takes the rest")


func _test_children_use_child_beds() -> void:
	var world := _make_world()
	var kids := _spawn(world, 2, 10)
	var adult := _spawn(world, 1)[0]
	var house := world.state.add_building(_house, Vector2i(8, 4))
	_check(kids[0].is_child() and not adult.is_child(), "age 10 is a child, age 20 an adult")
	_check(kids[0].home == house and kids[1].home == null, "one child takes the child bed, the other stays homeless")
	_check(adult.home == house and _residents(world, house) == 2, "the adult takes an adult bed")
	var worker_age := _spawn(world, 1, _unit.adult_age)[0]
	_check(not worker_age.is_child(), "a settler of exactly the adult age is an adult")


func _test_site_is_not_a_home() -> void:
	var world := _make_world()
	var adult := _spawn(world, 1)[0]
	var site := world.state.add_construction_site(_house, Vector2i(8, 4))
	world.system.settle_homeless()
	_check(adult.home == null, "an unfinished house takes nobody")
	world.state.finish_construction(site)
	_check(adult.home == site, "when it is finished the settler moves in")
	_check(world.state.buildings.has(world.state.add_building(_store, Vector2i(14, 4))) and _spawn(world, 1)[0].home == null, "a storehouse has no beds")


func _test_demolished_house() -> void:
	var world := _make_world()
	var adults := _spawn(world, 2)
	var house := world.state.add_building(_house, Vector2i(8, 4))
	var spare := world.state.add_building(_house, Vector2i(14, 4))
	world.state.remove_building(house)
	_check(adults.filter(func(w: Worker) -> bool: return w.home == null).size() == 2 and world.system.workers.size() == 2, "its residents are homeless, nobody is deleted")
	world.system.tick(2.0)   # the planning tick re-homes them
	_check(adults.all(func(w: Worker) -> bool: return w.home == spare), "they move into the free beds of the other house")


func _test_children_do_no_jobs() -> void:
	var world := _make_world()
	var child := _spawn(world, 1, 10)[0]
	var store := world.state.add_building(_store, Vector2i(20, 8))
	var source := world.state.add_building(StateFactory.timed_producer(load("res://data/buildings/woodcutter.tres")), Vector2i(2, 2))
	source.storage.add_produced(load("res://data/resources/wood.tres"), 20)
	world.system.plan_jobs()
	_check(not world.system.board.open_jobs().is_empty() and store != null, "(setup) there is a job to do")
	var service := PathfindingService.new(world.state, _terrain)
	_check(not child.try_claim(world.system.board, service), "a child takes no job")
	var adult := _spawn(world, 1)[0]
	_check(adult.try_claim(world.system.board, service), "an adult next to it does take the job")


func _test_start_gender() -> void:
	var world := _make_world()
	var man := world.system.spawn_worker_at(_unit, Vector2i(2, 2), Worker.Gender.MALE)
	var woman := world.system.spawn_worker_at(_unit, Vector2i(4, 2), Worker.Gender.FEMALE)
	_check(not man.is_female() and woman.is_female(), "the gender can be fixed when spawning")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		_failures += 1
		print("FAIL: " + label)
