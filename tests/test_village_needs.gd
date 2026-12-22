extends SceneTree
## The "Village needs" lines: each rule fires and clears, red comes before amber before green,
## newest first, at most max_lines, green finished-notes expire with game time, ignored
## statuses are skipped, and the settlement is rechecked only every recompute_seconds.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_village_needs.gd

var _failures: int = 0
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_definition()
	_test_no_storehouse()
	_test_homeless()
	_test_hungry()
	_test_building_status()
	_test_low_food()
	_test_idle_with_free_slots()
	_test_green_finished()
	_test_order_newest_first_and_max()
	_test_recompute_throttle_and_changed()
	_test_miller_without_baker()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var needs: VillageNeeds


func _make_world(max_lines: int = 10) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, service)
	var def := (load("res://data/village_needs.tres") as VillageNeedsDef).duplicate() as VillageNeedsDef
	def.max_lines = max_lines
	world.needs = VillageNeeds.new()
	world.needs.setup(world.state, world.system, def, _hunger, _catalog)
	return world


func _refresh(world: World) -> void:
	world.needs.tick(1.0)


func _texts(world: World) -> Array[String]:
	var result: Array[String] = []
	for line in world.needs.lines():
		result.append(line.text)
	return result


func _has(world: World, text: String) -> bool:
	return _texts(world).has(text)


func _test_definition() -> void:
	var def: VillageNeedsDef = load("res://data/village_needs.tres")
	_check(def.low_food_meals == 4.0 and def.green_hold_hours == 6.0 and def.max_lines == 3 and def.recompute_seconds == 0.5, "the numbers come from data/village_needs.tres")
	_check(def.ignored_statuses.has("Waiting for spring"), "Waiting for spring is ignored by default")


func _test_no_storehouse() -> void:
	var world := _make_world()
	_refresh(world)
	_check(not _has(world, "No storehouse"), "no settlers: no storehouse line")
	world.system.spawn_worker_at(_unit, Vector2i(5, 5))
	_refresh(world)
	_check(_has(world, "No storehouse"), "a settler but no storehouse: red line")
	_check(world.needs.lines()[0].severity == VillageNeeds.Severity.RED, "it is red")
	world.state.add_building(_storehouse, Vector2i(14, 2))
	_refresh(world)
	_check(not _has(world, "No storehouse"), "a storehouse clears it")


func _test_homeless() -> void:
	var world := _make_world()
	var store := world.state.add_building(_storehouse, Vector2i(14, 2))
	var worker := world.system.spawn_worker_at(_unit, Vector2i(5, 5))
	_refresh(world)
	_check(_has(world, "1 settler has no home"), "one homeless settler (%s)" % str(_texts(world)))
	world.system.spawn_worker_at(_unit, Vector2i(6, 5))
	_refresh(world)
	_check(_has(world, "2 settlers have no home"), "two homeless settlers")
	for each in world.system.workers:
		each.home = store   # any building will do as a home; a real house would spawn settlers
	_refresh(world)
	_check(not _has(world, "2 settlers have no home") and worker.home != null, "homes clear the line")


func _test_hungry() -> void:
	var world := _make_world()
	world.state.add_building(_storehouse, Vector2i(14, 2))
	var worker := world.system.spawn_worker_at(_unit, Vector2i(5, 5))
	worker.hunger_status = "Hungry: no food"
	_refresh(world)
	_check(_has(world, "1 settler hungry, no food"), "a hungry settler with no food (%s)" % str(_texts(world)))
	worker.hunger_status = ""
	_refresh(world)
	_check(not _has(world, "1 settler hungry, no food"), "fed again clears it")


func _test_building_status() -> void:
	var world := _make_world()
	var cutter := world.state.add_building(_woodcutter, Vector2i(2, 2))
	cutter.display_name = "Woodcutter 1"
	cutter.set_status("No trees")
	_refresh(world)
	_check(_has(world, "Woodcutter 1: no trees"), "a stuck building is listed (%s)" % str(_texts(world)))
	var line := world.needs.lines()[0]
	_check(line.severity == VillageNeeds.Severity.AMBER and line.building == cutter, "amber, and it points at the building")
	cutter.set_status("Waiting for spring")
	_refresh(world)
	_check(world.needs.lines().is_empty(), "an ignored status is skipped")
	cutter.set_status("")
	_refresh(world)
	_check(world.needs.lines().is_empty(), "no status, no line")


func _test_low_food() -> void:
	var world := _make_world()
	world.state.add_building(_storehouse, Vector2i(14, 2))
	world.system.spawn_worker_at(_unit, Vector2i(5, 5))
	_refresh(world)
	_check(_has(world, "Food is running low"), "no food: running low")
	world.state.stockpile.add({_berries: 100})
	_refresh(world)
	_check(not _has(world, "Food is running low"), "plenty of food clears it")


func _test_idle_with_free_slots() -> void:
	var world := _make_world()
	world.state.add_building(_storehouse, Vector2i(14, 2))
	world.system.spawn_worker_at(_unit, Vector2i(5, 5))
	_refresh(world)
	_check(_has(world, "1 idle settler, jobs open"), "an idle settler beside a free storehouse slot (%s)" % str(_texts(world)))
	var cutter := world.state.add_building(_woodcutter, Vector2i(2, 2))
	var worker: Worker = world.system.workers[0]
	world.state.execute(AssignWorkerCommand.new(worker, cutter))
	_refresh(world)
	_check(not _has(world, "1 idle settler, jobs open"), "an assigned settler is not idle")
	worker.state = Worker.State.WORKING
	var other := world.system.spawn_worker_at(_unit, Vector2i(6, 5))
	other.state = Worker.State.TO_PICKUP
	_refresh(world)
	_check(not _has(world, "1 idle settler, jobs open"), "a busy hauler is not counted")


func _test_green_finished() -> void:
	var world := _make_world()
	var site := world.state.add_construction_site(_house, Vector2i(10, 10))
	world.state.finish_construction(site)
	var finished := "%s finished" % site.display_name
	_check(_has(world, finished), "a finished building shows at once (%s)" % str(_texts(world)))
	var line: VillageNeeds.Line = null
	for candidate in world.needs.lines():
		if candidate.text == finished:
			line = candidate
	_check(line != null and line.severity == VillageNeeds.Severity.GREEN and line.building == site, "it is green and points at the building")
	world.state.clock.advance(30.0)   # 3 game hours
	_refresh(world)
	_check(_has(world, finished), "still there after 3 game hours")
	world.state.clock.advance(40.0)   # 7 hours in all
	_refresh(world)
	_check(not _has(world, finished), "gone after green_hold_hours")


func _test_order_newest_first_and_max() -> void:
	var world := _make_world()
	var worker := world.system.spawn_worker_at(_unit, Vector2i(5, 5))
	_refresh(world)   # homeless + no storehouse, both red, same time
	world.state.clock.advance(20.0)   # 2 game hours later
	worker.hunger_status = "Hungry: no food"
	var cutter := world.state.add_building(_woodcutter, Vector2i(2, 2))
	cutter.set_status("No trees")
	var site := world.state.add_construction_site(_house, Vector2i(10, 10))
	world.state.finish_construction(site)
	_refresh(world)
	var kinds: Array[int] = []
	for line in world.needs.lines():
		kinds.append(line.severity)
	var sorted := kinds.duplicate()
	sorted.sort()
	_check(kinds == sorted and kinds[0] == VillageNeeds.Severity.RED and kinds[-1] == VillageNeeds.Severity.GREEN, "red before amber before green (%s)" % str(kinds))
	_check(world.needs.lines()[0].text == "1 settler hungry, no food", "the newest red line comes first (%s)" % str(_texts(world)))
	var small := _make_world(3)
	small.system.spawn_worker_at(_unit, Vector2i(5, 5)).hunger_status = "Hungry: no food"
	small.state.add_building(_woodcutter, Vector2i(2, 2)).set_status("No trees")
	_refresh(small)
	_check(small.needs.lines().size() == 3, "at most max_lines lines (%d)" % small.needs.lines().size())
	_check(small.needs.lines()[0].severity == VillageNeeds.Severity.RED, "the cut drops the less urgent lines")


func _test_recompute_throttle_and_changed() -> void:
	var world := _make_world()
	var changes: Array[int] = [0]
	world.needs.changed.connect(func() -> void: changes[0] += 1)
	world.system.spawn_worker_at(_unit, Vector2i(5, 5))
	world.needs.tick(0.2)
	_check(world.needs.lines().is_empty(), "less than recompute_seconds: nothing rechecked yet")
	world.needs.tick(0.2)
	_check(world.needs.lines().is_empty(), "still too early (0.4 s)")
	world.needs.tick(0.2)
	_check(not world.needs.lines().is_empty() and changes[0] == 1, "after 0.6 s the lines appear and changed fires once")
	world.needs.tick(0.5)
	world.needs.tick(0.5)
	_check(changes[0] == 1, "nothing changed, so changed does not fire again")
	world.state.add_building(_storehouse, Vector2i(14, 2))
	world.needs.tick(0.5)
	_check(changes[0] == 2, "a changed list fires changed again")


func _test_miller_without_baker() -> void:
	var text := "No baker: flour is piling up"
	var world := _make_world()
	var unit: UnitDef = load("res://data/units/worker.tres")
	var mill := world.state.add_building(load("res://data/buildings/mill.tres") as BuildingDef, Vector2i(3, 3))
	_refresh(world)
	_check(not _has(world, text), "an empty mill says nothing about bakers")
	var miller := world.system.spawn_worker_at(unit, Vector2i(3, 10))
	world.state.execute(AssignWorkerCommand.new(miller, mill))
	_refresh(world)
	_check(_has(world, text), "a miller and no baker: warned (%s)" % str(_texts(world)))
	mill.work_paused = true
	_refresh(world)
	_check(not _has(world, text), "a paused mill makes nothing")
	mill.work_paused = false
	var bakery := world.state.add_building(load("res://data/buildings/bakery.tres") as BuildingDef, Vector2i(10, 3))
	var baker := world.system.spawn_worker_at(unit, Vector2i(10, 10))
	world.state.execute(AssignWorkerCommand.new(baker, bakery))
	_refresh(world)
	_check(not _has(world, text), "with a baker the line goes")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
