extends SceneTree
## SettlementSummary: settlers, beds (finished houses only), homeless, working/idle,
## meals, and the deferred `changed` signal.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_settlement_summary.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _resources: ResourceCatalog = load("res://data/resource_catalog.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")


class World:
	var state: GameState
	var system: WorkerSystem
	var summary: SettlementSummary
	var changes: int = 0

	func count_change() -> void:
		changes += 1


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_beds_and_homeless()
	_test_site_not_counted()
	_test_demolished_house()
	_test_working_and_idle()
	_test_meals()
	await _test_changed_deferred()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, service)
	world.system.set_hunger_def(_hunger)
	world.summary = SettlementSummary.new()
	world.summary.setup(world.state, world.system, _resources, _hunger, 24)
	return world


func _test_beds_and_homeless() -> void:
	var world := _make_world()
	_check(world.summary.settlers() == 0 and world.summary.beds() == 0 and world.summary.homeless() == 0, "empty settlement: all zero")
	world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	world.system.spawn_worker_at(_unit, Vector2i(12, 10))
	_check(world.summary.settlers() == 2 and world.summary.homeless() == 2 and world.summary.beds_used() == 0, "starting workers are homeless")
	world.state.add_building(_house, Vector2i(2, 2))
	_check(world.summary.house_count() == 1, "one finished house")
	_check(world.summary.beds() == _house.beds(), "beds = adult + child beds of the house")
	_check(world.summary.settlers() == 2, "the house spawned nobody")
	_check(world.summary.beds_used() == 2 and world.summary.homeless() == 0, "both starters moved into the house")
	_check(world.summary.beds_per_house() == _house.beds(), "same beds in every house")
	world.state.add_building(_store, Vector2i(8, 2))
	_check(world.summary.beds() == _house.beds(), "a storehouse has no beds")


func _test_site_not_counted() -> void:
	var world := _make_world()
	var site := world.state.add_construction_site(_house, Vector2i(2, 2))
	_check(world.summary.beds() == 0 and world.summary.house_count() == 0, "a construction site has no beds")
	world.state.finish_construction(site)
	_check(world.summary.beds() == _house.beds(), "a finished house has beds")


func _test_demolished_house() -> void:
	var world := _make_world()
	world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	var house := world.state.add_building(_house, Vector2i(2, 2))
	_check(world.summary.homeless() == 0 and world.summary.settlers() == 1, "nobody homeless with a bed each")
	world.state.remove_building(house)
	_check(world.summary.beds() == 0, "no beds after demolishing")
	_check(world.summary.homeless() == world.summary.settlers() and world.summary.settlers() > 0, "its settlers are homeless now")


func _test_working_and_idle() -> void:
	var world := _make_world()
	var a := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	var b := world.system.spawn_worker_at(_unit, Vector2i(12, 10))
	_check(world.summary.idle() == 2 and world.summary.working() == 0, "both idle")
	a.state = Worker.State.CHOPPING
	_check(world.summary.idle() == 1 and world.summary.working() == 1, "one working, one idle")
	b.state = Worker.State.EATING
	_check(world.summary.working() == 2, "eating counts as not idle")


func _test_meals() -> void:
	var world := _make_world()
	var store := world.state.add_building(_store, Vector2i(2, 2))
	store.storage.put_back(_food, 50)
	store.storage.put_back(_berries, 20)
	store.storage.put_back(_wood, 30)
	var old_food := 50.0 * _food.food_value * _hunger.hunger_per_food_value / _hunger.max_hunger
	var old_berries := 20.0 * _berries.food_value * _hunger.hunger_per_food_value / _hunger.max_hunger
	_check(is_equal_approx(world.summary.meals_of(_food), old_food), "meals_of matches the old formula")
	_check(is_equal_approx(world.summary.food_meals(), old_food + old_berries), "food_meals adds the food types")
	_check(is_equal_approx(SettlementSummary.meals_from(world.state.stockpile, _berries, _hunger), old_berries), "static meals_from")
	_check(world.summary.food_types().has(_food) and world.summary.food_types().has(_berries) and not world.summary.food_types().has(_wood), "food_types: food only")
	store.storage.reserve_take(_berries, 20)
	_check(is_equal_approx(world.summary.food_meals(), old_food), "claimed food is not counted")
	world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	world.system.spawn_worker_at(_unit, Vector2i(12, 10))
	var expected := 2.0 * _hunger.loss_per_game_hour * 24.0 / _hunger.max_hunger
	_check(is_equal_approx(world.summary.meals_eaten_per_day(), expected), "meals eaten per day = %.2f" % expected)


func _test_changed_deferred() -> void:
	var world := _make_world()
	world.summary.changed.connect(world.count_change)
	world.state.add_building(_house, Vector2i(2, 2))
	world.state.add_building(_store, Vector2i(8, 2))
	world.state.stockpile.add({_wood: 5})
	_check(world.changes == 0, "changed is not emitted at once")
	await process_frame
	_check(world.changes == 1, "changed fires once per frame after several events (got %d)" % world.changes)
	world.state.add_building(_store, Vector2i(14, 2))
	await process_frame
	_check(world.changes == 2, "changed fires again for a later event")
	await process_frame
	_check(world.changes == 2, "and not without an event")


func _check(condition: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", label])
	if not condition:
		_failures += 1
