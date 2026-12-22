extends SceneTree
## Fire and wells: only open flames start fires (houses only in winter and lived in), never in the
## grace days; settlers carry water from a well or lake and put it out; with no water the building
## burns down (a warehouse keeps half its goods); fire jumps 1 empty tile but not 2; children stay
## away; a hauler's load goes back; the save keeps a burning building; warnings and chronicle.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_fire.gd

var _failures: int = 0
var _rules: GameRulesDef
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _well: BuildingDef = load("res://data/buildings/well.tres")
var _bakery: BuildingDef = load("res://data/buildings/bakery.tres")
var _brick: BuildingDef = load("res://data/buildings/brick_house.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var fire: FireSystem


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_rules = GameRulesDef.new()
	_rules.fire = load("res://data/fire.tres")
	_rules.pile_type = load("res://data/buildings/pile.tres")
	_test_open_flames()
	_test_grace_and_gap()
	_test_well_saves_house()
	_test_lake_is_water()
	_test_no_water_burns()
	_test_warehouse_salvage()
	_test_spread()
	_test_who_fights()
	_test_carriers_eat()
	_test_save()
	_test_warning()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world(map: MapData = null) -> World:
	var world := World.new()
	world.state = GameState.new(map if map != null else MapData.new(30, 30))
	world.state.rules = _rules
	world.state.clock = GameClock.new(_clock_def)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.fire = world.system.fire
	world.fire.rng.seed = 1
	return world


func _people(world: World, count: int, cell: Vector2i = Vector2i(12, 12)) -> void:
	for i in count:
		world.system.spawn_worker_at(_unit, cell + Vector2i(i, 0))


## Runs the rules for `seconds` without moving the clock (no random fires).
func _run(world: World, seconds: float) -> void:
	var step := 0.05
	for i in int(seconds / step):
		world.system.tick(step)
		world.system.move_workers(step)


func _set_day(world: World, day: int) -> void:
	world.state.clock.total_hours = (day - 1) * 24.0 + 1.0


func _test_open_flames() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(4, 4))
	var brick := world.state.add_building(_brick, Vector2i(10, 4))
	var bakery := world.state.add_building(_bakery, Vector2i(16, 4))
	_people(world, 1)
	world.system.settle_homeless()
	_check(not world.fire.has_open_flame(house), "a house has no fire lit in spring")
	_set_day(world, 10)
	_check(world.fire.has_open_flame(house), "a lived-in house has a lit hearth in winter")
	_check(not world.fire.has_open_flame(brick), "brick does not burn")
	_check(not world.fire.has_open_flame(bakery), "an unstaffed bakery oven is cold")


func _test_grace_and_gap() -> void:
	var world := _world()
	var tavern: BuildingDef = load("res://data/buildings/tavern.tres")
	world.state.add_building(tavern, Vector2i(4, 4))
	var starts: Array[int] = []
	world.fire.fire_started.connect(func(b: PlacedBuilding, _spread: bool) -> void:
		starts.append(world.state.clock.day())
		b.flames = 0.0)
	for hour in 24 * 600:
		world.state.clock.total_hours = hour
		world.fire.tick(0.0)
	_check(not starts.is_empty(), "fires do happen over 600 days (%d)" % starts.size())
	_check(starts.min() > _rules.fire.grace_days, "none in the grace days")
	for i in range(1, starts.size()):
		_check(starts[i] - starts[i - 1] >= _rules.fire.min_days_between, "fires are spaced out")


func _test_well_saves_house() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(8, 8))
	world.state.add_building(_well, Vector2i(12, 8))
	_people(world, 4)
	var out: Array[PlacedBuilding] = []
	world.fire.fire_put_out.connect(func(b: PlacedBuilding) -> void: out.append(b))
	_check(world.state.execute(StartFireCommand.new(world.fire, house)), "a house can be set alight")
	_run(world, 60.0)
	_check(out == [house] and world.state.buildings.has(house), "4 settlers with a close well save it")
	_check(world.fire.fighters_of(house).is_empty(), "they stop carrying once it is out")


func _test_lake_is_water() -> void:
	var map := MapData.new(30, 30)
	for y in range(6, 12):
		map.set_tile(14, y, MapData.Tile.WATER)
	var world := _world(map)
	var house := world.state.add_building(_house, Vector2i(8, 8))
	_people(world, 4, Vector2i(8, 14))
	_check(world.fire.water_spot(house) != null, "a lake is a water source")
	world.fire.ignite(house)
	_run(world, 60.0)
	_check(world.state.buildings.has(house) and not house.is_burning(), "lake buckets put it out")


func _test_no_water_burns() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(8, 8))
	_people(world, 4)
	world.system.settle_homeless()
	var burned: Array[PlacedBuilding] = []
	world.fire.building_burned.connect(func(b: PlacedBuilding) -> void: burned.append(b))
	world.fire.ignite(house)
	_run(world, 90.0)
	_check(burned == [house] and not world.state.buildings.has(house), "with no water it burns down")
	_check(world.system.workers.all(func(w: Worker) -> bool: return w.home == null), "its residents are homeless")


func _test_warehouse_salvage() -> void:
	var world := _world()
	var store := world.state.add_building(_store, Vector2i(8, 8))
	store.storage.put_back(_wood, 40)
	world.fire.ignite(store)
	_run(world, 90.0)
	_check(world.state.buildings.size() == 1 and world.state.buildings[0].type.is_pile, "a pile is left")
	_check(world.state.buildings[0].storage.get_amount(_wood) == 20, "half the wood is saved")


func _test_spread() -> void:
	var normal := _rules.fire
	_rules.fire = normal.duplicate()
	_rules.fire.spread_chance_per_second = 1.0
	var world := _world()
	var first := world.state.add_building(_house, Vector2i(4, 4))
	var near := world.state.add_building(_house, Vector2i(6, 4))     # 1 empty tile
	var far := world.state.add_building(_house, Vector2i(4, 7))      # 2 empty tiles
	_check(FireSystem.gap_between(first, near) == 1 and FireSystem.gap_between(first, far) == 2, "gaps measured")
	var reached: Dictionary[PlacedBuilding, bool] = {}
	world.fire.fire_started.connect(func(b: PlacedBuilding, _spread: bool) -> void: reached[b] = true)
	world.fire.ignite(first)
	first.flames = 1.0
	_run(world, 44.0)
	_check(reached.has(near), "fire jumps 1 empty tile")
	_check(not reached.has(far), "2 empty tiles are safe")
	_rules.fire = normal


func _test_who_fights() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(8, 8))
	world.state.add_building(_well, Vector2i(12, 8))
	_people(world, 3)
	var child := world.system.workers[0]
	child.age = 5
	var loaded := world.system.workers[1]
	loaded.carried_resource = _wood
	loaded.carried_amount = 5
	_check(not world.fire.can_fight(child), "children stay away")
	_check(not world.fire.can_fight(loaded), "full hands finish first")
	world.fire.ignite(house)
	world.fire.call_fighters(house)
	_check(world.fire.fighters_of(house).size() == 1, "only the free adult goes")


func _test_carriers_eat() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(8, 8))
	world.state.add_building(_well, Vector2i(12, 8))
	var store := world.state.add_building(_store, Vector2i(16, 12))
	store.storage.deposit(load("res://data/resources/berries.tres"), 20)
	world.system.set_hunger_def(load("res://data/hunger.tres"))
	_people(world, 1)
	var carrier := world.system.workers[0]
	world.fire.ignite(house)
	world.fire.call_fighters(house)
	_check(carrier.task is BucketTask, "goes to the fire")
	carrier.hunger = 5.0
	var ate := false
	for i in 1200:
		house.flames = 0.5   # keep it burning, but never burn down
		house.fire_damage = 0.0
		_run(world, 0.05)
		if carrier.task is EatTask:
			ate = true
			break
	_check(ate, "a hungry carrier stops to eat")
	world.fire.call_fighters(house)
	_check(carrier.task is EatTask, "and is not called away from the meal")


func _test_save() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(8, 8))
	world.fire.ignite(house)
	house.fire_damage = 0.25
	var data := SaveBuildingSerializer.write(world.state, world.system)
	_check(data[0]["flames"] == house.flames and data[0]["fire_damage"] == 0.25, "the save keeps the fire")


func _test_warning() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(4, 4))
	_check(world.fire.water_distance(house) < 0.0, "no water at all")
	world.state.add_building(_well, Vector2i(8, 4))
	_check(world.fire.water_distance(house) > 0.0, "a new well counts")


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failures += 1
		print("FAIL: " + what)
