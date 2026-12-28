extends SceneTree
## Hunger and eating: hunger drops with game time (not while paused, never below 0), a hungry
## worker walks to food in a storehouse after its current task (never while carrying), eats,
## and refills; claimed food is not counted twice; no food = "Hungry: no food" and slower work;
## nobody dies.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_hunger.gd

var _failures: int = 0
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _hut: BuildingDef = load("res://data/buildings/forager_hut.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _def: HungerDef = load("res://data/hunger.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_definition()
	_test_hunger_drops_with_game_time()
	_test_floor_and_nobody_dies()
	_test_claim_not_counted_twice()
	_test_hungry_worker_eats()
	_test_claim_released_on_cancel()
	_test_never_eats_while_carrying()
	_test_no_food()
	_test_slower_work_when_hungry()
	_test_food_removed_mid_walk()
	_test_builder_leaves_to_eat()
	_test_unreachable_food_keeps_the_job()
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
	world.system.set_hunger_def(_def)
	return world


func _add_store(world: World, berries: int) -> void:
	world.store = world.state.add_building(_storehouse, Vector2i(14, 2))
	if berries > 0:
		world.state.stockpile.add({_berries: berries})


func _spawn(world: World, cell: Vector2i, hunger: float) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, cell)
	worker.hunger = hunger
	worker.traits.clear()   # random traits would change speed and hunger rates
	return worker


func _run(world: World, done: Callable, seconds: float) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		world.system.tick(0.05)
		world.system.move_workers(0.05)
		passed += 0.05
	return passed


func _test_definition() -> void:
	_check(_def.max_hunger == 100.0 and _def.eat_below == 30.0 and _def.hungry_work_multiplier == 0.5, "the hunger numbers come from data/hunger.tres")
	_check(_berries.food_value > 0.0, "berries are food")


func _test_hunger_drops_with_game_time() -> void:
	var world := _make_world()
	var worker := _spawn(world, Vector2i(5, 5), 100.0)
	var hours := HungerSystem.new(_def, 10.0)
	var workers: Array[Worker] = [worker]
	hours.tick(workers, 10.0)   # one game hour at 10 s per hour
	_check(is_equal_approx(worker.hunger, 100.0 - _def.loss_per_game_hour), "one game hour costs loss_per_game_hour (%.2f)" % worker.hunger)
	hours.tick(workers, 0.0)
	_check(is_equal_approx(worker.hunger, 100.0 - _def.loss_per_game_hour), "a game delta of 0 (paused) loses nothing")
	hours.tick(workers, 5.0)
	_check(is_equal_approx(worker.hunger, 100.0 - 1.5 * _def.loss_per_game_hour), "half an hour costs half as much")
	# Real clock: paused loses nothing, running does.
	var before := worker.hunger
	world.state.clock.set_paused(true)
	hours.tick(workers, world.state.clock.advance(100.0))
	_check(worker.hunger == before, "while the clock is paused hunger stays")
	world.state.clock.set_paused(false)
	hours.tick(workers, world.state.clock.advance(10.0))
	_check(worker.hunger < before, "with the clock running hunger drops")


func _test_floor_and_nobody_dies() -> void:
	var world := _make_world()
	var worker := _spawn(world, Vector2i(5, 5), 2.0)
	var system := HungerSystem.new(_def, 10.0)
	var workers: Array[Worker] = [worker]
	system.tick(workers, 100000.0)
	_check(worker.hunger == 0.0, "hunger stops at 0")
	system.tick(workers, 100.0)
	_check(worker.hunger >= 0.0 and world.system.workers.has(worker), "nobody dies from hunger")


func _test_claim_not_counted_twice() -> void:
	var world := _make_world()
	_add_store(world, 5)
	var finder: FoodFinder = world.system.food_finder
	_check(finder.has_food(), "food in the storehouse is found")
	_check(world.state.stockpile.total(_berries) == 5, "(setup) 5 berries count")
	var choice := finder.find_nearest(Vector2i(14, 10))
	_check(not choice.is_empty() and choice["building"] == world.store, "the storehouse is chosen")
	_check(finder.claim(choice, 3), "3 berries can be claimed")
	_check(world.state.stockpile.total(_berries) == 2, "claimed food is not counted twice")
	finder.release(choice, 3)
	_check(world.state.stockpile.total(_berries) == 5, "releasing gives it back")
	var empty := _make_world()
	_check(not empty.system.food_finder.has_food() and empty.system.food_finder.find_nearest(Vector2i(5, 5)).is_empty(), "no storehouse, no food")


func _test_hungry_worker_eats() -> void:
	var world := _make_world()
	_add_store(world, 2)
	var worker := _spawn(world, Vector2i(14, 10), 25.0)
	world.system.tick(0.5)
	_check(worker.state == Worker.State.TO_EAT and WorkerText.state_text(worker) == "Going to eat", "a hungry idle worker goes to eat")
	_check(world.state.stockpile.total(_berries) < 2, "its food is claimed")
	_run(world, func() -> bool: return worker.state == Worker.State.EATING, 30.0)
	_check(worker.state == Worker.State.EATING and WorkerText.state_text(worker) == "Eating", "at the storehouse it eats")
	_run(world, func() -> bool: return worker.state == Worker.State.IDLE, 30.0)
	var gain := 2.0 * _berries.food_value * _def.hunger_per_food_value
	_check(is_equal_approx(worker.hunger, 25.0 + gain), "hunger rises by units x food_value x hunger_per_food_value (%.1f)" % worker.hunger)
	_check(world.state.stockpile.total(_berries) == 0, "the berries are gone from the stock")
	_check(world.store.storage.get_amount(_berries) == 0, "and from the storehouse")
	_check(not worker.wants_to_eat(), "it is no longer hungry")


func _test_claim_released_on_cancel() -> void:
	var world := _make_world()
	_add_store(world, 4)
	var worker := _spawn(world, Vector2i(14, 10), 10.0)
	world.system.tick(0.5)
	_check(worker.task is EatTask, "(setup) it is on its way to eat")
	_check(world.state.stockpile.total(_berries) < 4, "(setup) food is claimed")
	worker.drop_task()
	_check(world.state.stockpile.total(_berries) == 4, "dropping the task gives the claim back")


## A forager picking berries is never sent to eat while it carries them or is mid-task.
func _test_never_eats_while_carrying() -> void:
	var world := _make_world()
	_add_store(world, 10)
	var hut := world.state.add_building(_hut, Vector2i(2, 2))
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.BERRY_BUSH)
	var worker := _spawn(world, hut.entrance_cell(), 100.0)
	world.state.execute(AssignWorkerCommand.new(worker, hut))
	_run(world, func() -> bool: return worker.task is PickBerriesTask, 20.0)
	worker.hunger = 10.0   # gets hungry in the middle of the picking trip
	var bad := false
	var ate := false
	var passed := 0.0
	var picked := worker.task is PickBerriesTask
	while passed < 120.0 and not ate:
		world.system.tick(0.05)
		world.system.move_workers(0.05)
		passed += 0.05
		var eating := worker.state == Worker.State.TO_EAT or worker.state == Worker.State.EATING
		if worker.task is PickBerriesTask:
			picked = true
		if eating and (worker.carried_amount > 0 or worker.task is PickBerriesTask):
			bad = true
		if worker.hunger > 50.0:
			ate = true
	_check(picked, "(setup) the hungry forager still started picking (eating waits for a free moment)")
	_check(not bad, "it never goes to eat while carrying or mid-task")
	_check(ate, "after its task it does go and eat (hunger %.1f)" % worker.hunger)


func _test_no_food() -> void:
	var world := _make_world()
	var worker := _spawn(world, Vector2i(5, 5), 10.0)
	world.system.tick(1.0)
	_check(worker.hunger_status == "Hungry: no food", "no food: status says Hungry: no food (\"%s\")" % worker.hunger_status)
	_check(is_equal_approx(worker.work_speed_multiplier(), _def.hungry_work_multiplier), "working at the hungry multiplier")
	_check(not worker.task is EatTask, "no eat task without food")
	var fed := _spawn(world, Vector2i(6, 5), 100.0)
	_check(is_equal_approx(fed.work_speed_multiplier(), 1.0), "a fed worker works at full speed")
	_check(worker.hunger >= 0.0, "nobody dies")


func _chop_time(hunger: float) -> float:
	var world := _make_world()
	var cutter := world.state.add_building(_woodcutter, Vector2i(2, 2))
	var tree := Vector2i(6, 6)
	world.state.set_tile(tree, MapData.Tile.TREE)
	var worker := _spawn(world, cutter.entrance_cell(), hunger)
	world.state.execute(AssignWorkerCommand.new(worker, cutter))
	return _run(world, func() -> bool: return world.state.map.get_tile(tree.x, tree.y) != MapData.Tile.TREE, 120.0)


func _test_slower_work_when_hungry() -> void:
	var fed := _chop_time(100.0)
	var hungry := _chop_time(10.0)
	print("  chop time fed %.1f s, hungry %.1f s" % [fed, hungry])
	_check(hungry > fed + 2.0, "a hungry woodcutter chops more slowly")


func _test_food_removed_mid_walk() -> void:
	var world := _make_world()
	_add_store(world, 4)
	var worker := _spawn(world, Vector2i(14, 15), 10.0)
	world.system.tick(0.5)
	_check(worker.state == Worker.State.TO_EAT, "(setup) it walks to eat")
	world.state.remove_building(world.store)
	_run(world, func() -> bool: return false, 3.0)
	_check(worker.state != Worker.State.TO_EAT and worker.state != Worker.State.EATING, "when the food building is gone it gives up")
	_check(not worker.task is EatTask, "and drops the eat task")
	_check(worker.hunger_status == "Hungry: no food", "and is hungry with no food (\"%s\")" % worker.hunger_status)
	_check(worker.hunger >= 0.0, "nobody dies")


func _test_builder_leaves_to_eat() -> void:
	var world := _make_world()
	_add_store(world, 4)
	var site := world.state.add_construction_site(_woodcutter, Vector2i(5, 8))
	var worker := _spawn(world, Vector2i(14, 10), 100.0)
	_check(worker.begin(SiteBuildTask.new(site, world.service)), "(setup) it goes to build")
	_run(world, func() -> bool: return worker.is_building(), 30.0)
	worker.hunger = 10.0
	world.system.tick(0.5)
	_check(worker.task is EatTask, "a hungry builder leaves the site to eat")


## The storehouse door is walled in by water: the food exists but nobody can walk to it.
func _test_unreachable_food_keeps_the_job() -> void:
	var world := _make_world()
	_add_store(world, 4)
	var cutter := world.state.add_building(_woodcutter, Vector2i(2, 2))
	var door := world.store.entrance_cell()
	for offset in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		world.state.set_tile(door + offset, MapData.Tile.WATER)
	var worker := _spawn(world, cutter.entrance_cell(), 100.0)
	world.state.execute(AssignWorkerCommand.new(worker, cutter))
	world.system.tick(0.5)
	worker.hunger = 10.0
	world.system.tick(0.5)
	_check(worker.task != null and not worker.task is EatTask, "with no way to the food it keeps its job")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
