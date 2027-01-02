extends SceneTree
## Illness and the healer: who falls ill and how likely, slower work and walking (also together
## with a cold home), care with herbs, grave illness and death and its limits, the healer
## gathering herbs (not in winter), the chronicle, the Village needs note and the save.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_illness.gd

var _failures: int = 0
var _def: IllnessDef = load("res://data/illness.tres")
var _warmth_def: WarmthDef = load("res://data/warmth.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _herbs: ResourceDef = load("res://data/resources/herbs.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _hut: BuildingDef = load("res://data/buildings/healers_hut.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_risk()
	_test_ill_is_slower()
	_test_start_day_and_limit()
	_test_untreated()
	_test_no_death_in_a_tiny_village()
	_test_care()
	_test_gathering()
	_test_chronicle_and_needs()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var illness: IllnessSystem


## `people` adults without a home, `goods` in a virtual warehouse, on day 5 (summer).
func _world(people: int, goods: Dictionary[ResourceDef, int] = {}) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(30, 30), goods)
	world.state.clock = GameClock.new(_clock_def)
	_set_day(world, 5)
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.illness = IllnessSystem.new(_def, world.state, world.system)
	world.illness.rng.seed = 1
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(10 + i, 10))
		world.system.workers[i].age = 25
	return world


func _set_day(world: World, day: int) -> void:
	world.state.clock.total_hours = (day - 1) * 24.0 + 1.0


## A finished healer's hut with the first settler as healer.
func _add_healer(world: World) -> PlacedBuilding:
	var hut := world.state.add_building(_hut, Vector2i(4, 4))
	world.state.execute(AssignWorkerCommand.new(world.system.workers[0], hut))
	return hut


func _test_risk() -> void:
	var world := _world(1)
	var worker: Worker = world.system.workers[0]
	worker.home = world.state.add_building(_house, Vector2i(20, 20))
	_check(is_equal_approx(world.illness.risk_for(worker), _def.daily_chance), "warm, fed and housed: the base chance")
	worker.is_cold = true
	worker.hunger_status = "Hungry: no food"
	worker.home = null
	var expected := minf(_def.daily_chance * _def.cold_chance_multiplier * _def.hungry_chance_multiplier * _def.homeless_chance_multiplier, 1.0)
	_check(is_equal_approx(world.illness.risk_for(worker), expected), "cold, hungry and homeless raise it")


func _test_ill_is_slower() -> void:
	var world := _world(1)
	var worker: Worker = world.system.workers[0]
	var work := worker.work_speed_multiplier()
	var walk := worker.walker.speed
	world.illness.make_ill(worker)
	_check(WorkerText.health_text(worker) == "Ill", "ill")
	_check(is_equal_approx(worker.work_speed_multiplier(), work * _def.ill_work_multiplier), "ill work speed")
	_check(is_equal_approx(worker.walker.speed, walk * _def.ill_walk_multiplier), "ill walking speed")
	worker.untreated_days = _def.grave_after_days
	world.illness.apply()
	worker.set_cold(true, _warmth_def.cold_work_multiplier, _warmth_def.cold_walk_multiplier)
	_check(worker.is_gravely_ill(), "grave after days without care")
	_check(is_equal_approx(worker.work_speed_multiplier(), work * _def.grave_work_multiplier * _warmth_def.cold_work_multiplier), "grave and cold multiply")
	_check(worker.work_speed_multiplier() >= work * 0.25 and worker.walker.speed >= walk * 0.55, "grave and cold is slow, not stopped")


func _test_start_day_and_limit() -> void:
	var world := _world(6)
	var certain := _def.duplicate() as IllnessDef
	certain.daily_chance = 1.0
	world.illness.def = certain
	_set_day(world, certain.first_day - 1)
	world.illness.on_new_day()
	_check(world.illness.ill_workers().is_empty(), "nobody is ill in the first days")
	_set_day(world, certain.first_day)
	world.illness.on_new_day()
	_check(world.illness.ill_workers().size() == 3, "at most half the village is ill")


func _test_untreated() -> void:
	var world := _world(5)
	var deadly := _def.duplicate() as IllnessDef
	deadly.daily_chance = 0.0
	deadly.grave_death_chance = 1.0
	world.illness.def = deadly
	var deaths: Array[String] = []
	world.illness.died.connect(func(_worker: Worker, line: String) -> void: deaths.append(line))
	var worker: Worker = world.system.workers[1]
	world.illness.make_ill(worker)
	world.illness.on_new_day()
	_check(worker.is_ill() and not worker.is_gravely_ill() and deaths.is_empty(), "one day without care is not grave")
	world.illness.on_new_day()
	_check(deaths.size() == 1 and world.system.workers.size() == 4, "a grave illness can kill")
	_check(world.state.life.memorials.size() == 1, "the dead are remembered")


func _test_no_death_in_a_tiny_village() -> void:
	var world := _world(3)
	var deadly := _def.duplicate() as IllnessDef
	deadly.daily_chance = 0.0
	deadly.grave_death_chance = 1.0
	deadly.min_adults = 3
	world.illness.def = deadly
	var worker: Worker = world.system.workers[0]
	world.illness.make_ill(worker)
	for i in deadly.ill_days:
		world.illness.on_new_day()
	_check(world.system.workers.size() == 3, "nobody dies with 3 adults or fewer")
	_check(not worker.is_ill() and is_equal_approx(worker.sick_work_multiplier, 1.0), "the illness passes by itself")
	deadly.min_adults = _def.min_adults
	world.illness.make_ill(worker)
	for i in deadly.grave_after_days:
		world.illness.on_new_day()
	_check(world.system.workers.size() == 2, "with the game's own numbers the last adults can die")


func _test_care() -> void:
	var world := _world(2, {_herbs: 1})
	var patient: Worker = world.system.workers[1]
	var quiet := _def.duplicate() as IllnessDef
	quiet.daily_chance = 0.0
	world.illness.def = quiet
	_add_healer(world)
	world.illness.make_ill(patient)
	world.illness.on_new_day()
	_check(patient.ill_days == quiet.ill_days - quiet.days_healed_with_care and patient.untreated_days == 0, "care heals faster")
	_check(world.state.stockpile.total(_herbs) == 0, "care uses one herb")
	world.illness.on_new_day()
	_check(patient.untreated_days == 1, "no herbs, no care")
	world.state.stockpile.add({_herbs: 5} as Dictionary[ResourceDef, int])
	patient.untreated_days = quiet.grave_after_days
	world.illness.on_new_day()
	_check(not patient.is_gravely_ill(), "care ends the grave illness")


func _test_gathering() -> void:
	var world := _world(1)
	world.state.map.set_tile(8, 8, MapData.Tile.TREE)
	var service := PathfindingService.new(world.state, _terrain)
	var system := WorkerSystem.new(world.state, service)
	var hut := world.state.add_building(_hut, Vector2i(4, 4))
	var healer := system.spawn_worker_at(_unit, hut.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(healer, hut))
	_run(system, 60.0)
	_check(hut.storage.get_amount(_herbs) > 0, "the healer brings herbs home (%d)" % hut.storage.get_amount(_herbs))
	_check(world.state.map.get_tile(8, 8) == MapData.Tile.TREE, "the tree stays")
	var before := hut.storage.get_amount(_herbs)
	_set_day(world, 10)
	_run(system, 30.0)
	_check(hut.storage.get_amount(_herbs) <= before + 2 and hut.status == "No herbs in winter", "nothing grows in winter: " + hut.status)


func _run(system: WorkerSystem, seconds: float) -> void:
	for i in int(seconds * 20.0):
		system.tick(0.05)
		system.move_workers(0.05)


func _test_chronicle_and_needs() -> void:
	var world := _world(2)
	var population := PopulationSystem.new(load("res://data/population.tres"), world.state, world.system, _unit, func() -> float: return 0.0)
	var recorder := ChronicleRecorder.new(load("res://data/chronicle.tres"), world.state, world.system, population)
	recorder.connect_illness(world.illness)
	var needs := VillageNeeds.new()
	needs.setup(world.state, world.system, load("res://data/village_needs.tres"), load("res://data/hunger.tres"), _catalog)
	world.illness.make_ill(world.system.workers[1])
	needs.set_illness(world.illness)
	_check(world.state.chronicle.has_entry(&"illness", world.system.workers[1].settler_id), "the chronicle notes the outbreak")
	_check(_has_line(needs, "1 ill, no healer"), "the note warns there is no healer")
	_add_healer(world)
	needs.set_illness(world.illness)
	_check(_has_line(needs, "1 ill, no herbs"), "the note warns there are no herbs")


func _has_line(needs: VillageNeeds, text: String) -> bool:
	return needs.lines().any(func(line: VillageNeeds.Line) -> bool: return line.text == text)


func _test_save() -> void:
	var world := _world(1)
	var worker: Worker = world.system.workers[0]
	world.illness.make_ill(worker)
	worker.untreated_days = 2
	var entry: Dictionary = SaveWorkerSerializer.write_workers(world.system, world.state)[0]
	_check(int(entry["ill_days"]) == _def.ill_days and int(entry["untreated_days"]) == 2, "the save keeps the illness")
	var ctx := SaveContext.new()
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.resource_catalog = _catalog
	var other := _world(0)
	var buildings: Array[PlacedBuilding] = []
	var restored := SaveWorkerSerializer.apply_workers([entry], other.system, other.state, buildings, ctx)
	other.illness.apply()
	_check(restored[0].is_gravely_ill() and is_equal_approx(restored[0].sick_work_multiplier, _def.grave_work_multiplier), "a loaded settler is still ill")
	entry.erase("ill_days")
	entry.erase("untreated_days")
	var old := SaveWorkerSerializer.apply_workers([entry], other.system, other.state, buildings, ctx)
	_check(not old[0].is_ill(), "an old save loads everyone healthy")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		_failures += 1
		printerr("  FAIL: ", what)
