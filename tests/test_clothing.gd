extends SceneTree
## Warm clothes: flax as a third crop that the weaver takes instead of wool; the tailor makes a set
## from cloth; adults dress themselves, children don't; a set wears a day each day; it adds
## happiness and softens a cold house; the save keeps it (loading: test_save_load).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_clothing.gd

var _failures: int = 0
var _def: ClothingDef = load("res://data/clothing.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _warmth: WarmthDef = load("res://data/warmth.tres")
var _happiness: HappinessDef = load("res://data/happiness.tres")
var _wool: ResourceDef = load("res://data/resources/wool.tres")
var _flax: ResourceDef = load("res://data/resources/flax.tres")
var _cloth: ResourceDef = load("res://data/resources/cloth.tres")
var _weaver: BuildingDef = load("res://data/buildings/weaver.tres")
var _tailor: BuildingDef = load("res://data/buildings/tailor.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	_test_workshops()
	_test_dressing_and_wear()
	_test_effects()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var building: PlacedBuilding
	var person: Worker


## A finished building with one worker inside, and `goods` in a virtual warehouse.
func _world(type: BuildingDef, goods: Dictionary[ResourceDef, int] = {}) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(20, 20), goods)
	var rules := GameRulesDef.new()
	rules.clothing = _def
	rules.happiness = _happiness
	world.state.rules = rules
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.building = world.state.add_building(type, Vector2i(4, 4))
	world.system.spawn_worker_at(_unit, world.building.entrance_cell())
	world.person = world.system.workers[0]
	world.state.assign_worker(world.person, world.building)
	return world


func _test_data() -> void:
	_check(_rules.clothing == _def and _def.wear_days == 12, "the game uses the clothing rules, one set a year")
	var farm: FarmWork = load("res://data/work/farm.tres")
	_check(farm.crops.any(func(crop: CropDef) -> bool: return crop.yields == _flax), "farms can sow flax")
	for id: String in ["storehouse", "large_storehouse"]:
		var store: BuildingDef = load("res://data/buildings/%s.tres" % id)
		_check(store.storage.has(_flax) and store.storage.has(_def.resource), "the %s holds flax and clothes" % id)


func _test_workshops() -> void:
	for fibre: ResourceDef in [_wool, _flax]:
		var world := _world(_weaver)
		world.building.storage.add_produced(fibre, 4)
		world.person.state = Worker.State.AT_WORKPLACE
		for i in 500:
			world.system.tick(0.1)
		_check(world.building.storage.get_amount(_cloth) == 2, "4 %s made 2 cloth" % fibre.id)
	var tailor := _world(_tailor)
	tailor.building.storage.add_produced(_cloth, 2)
	tailor.person.state = Worker.State.AT_WORKPLACE
	for i in 500:
		tailor.system.tick(0.1)
	var made: int = tailor.building.storage.get_amount(_def.resource) + (1 if tailor.person.clothes_left > 0 else 0)
	_check(made == 1, "2 cloth made 1 set of clothes, in the shop or already worn")


func _test_dressing_and_wear() -> void:
	var clothes := _def.resource
	var world := _world(_weaver)
	var person := world.person
	ClothingSystem.dress(world.system.workers, world.state.stockpile)
	_check(not person.has_warm_clothes() and WorkerText.clothes_text(person) == "Plain", "none stored: plain clothes")
	world.state.stockpile.add({clothes: 2})
	world.system.tick(WorkerSystem.CLAIM_INTERVAL)
	_check(person.clothes_left == 12 and world.state.stockpile.total(clothes) == 1, "an adult takes one set")
	ClothingSystem.wear_day(world.system.workers)
	_check(WorkerText.clothes_text(person) == "Warm, 11 days left", "a day wears it by one (%s)" % WorkerText.clothes_text(person))
	for i in 11:
		ClothingSystem.wear_day(world.system.workers)
	_check(not person.has_warm_clothes(), "it wears out")
	ClothingSystem.wear_day(world.system.workers)
	_check(person.clothes_left == 0, "never below nothing")
	person.age = person.type.adult_age - 1
	ClothingSystem.dress(world.system.workers, world.state.stockpile)
	_check(not person.has_warm_clothes() and world.state.stockpile.total(clothes) == 1, "a child takes none")


func _test_effects() -> void:
	var world := _world(_weaver)
	var person := world.person
	world.system.happiness.refresh()
	var plain := person.happiness
	person.put_on_clothes()
	world.system.happiness.refresh()
	_check(person.happiness == plain + 10, "warm clothes add 10 happiness")
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var winter := 0.0
	while not world.state.clock.season().needs_heating:
		winter += 24.0
		world.state.clock.total_hours = winter
	var warmth := WarmthSystem.new(_warmth, world.state, world.system, load("res://data/resource_catalog.tres"))
	person.home = null
	warmth.apply()
	_check(person.is_cold and is_equal_approx(person.cold_work_multiplier, 0.85), "cold but dressed: 85%")
	person.clothes_left = 0
	warmth.apply()
	_check(is_equal_approx(person.cold_work_multiplier, 0.7), "cold in plain clothes: 70%")


func _test_save() -> void:
	var world := _world(_weaver)
	world.person.clothes_left = 5
	var data := SaveWorkerSerializer.write_workers(world.system, world.state)
	_check(data[0]["clothes_left"] == 5, "the save keeps the clothes")


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures += 1
	print(("ok: " if condition else "FAIL: ") + text)
