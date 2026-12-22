extends SceneTree
## Bees: the apiary makes honey and beeswax and rests in winter, the chandler makes candles, lived-in
## houses burn them in autumn and winter (happier, and the save keeps it), and fields near a working
## apiary grow faster.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_beehives.gd

var _failures: int = 0
var _apiary: BuildingDef = load("res://data/buildings/apiary.tres")
var _chandler: BuildingDef = load("res://data/buildings/chandler.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _farm: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _candle_def: CandleDef = load("res://data/candles.tres")
var _happiness: HappinessDef = load("res://data/happiness.tres")
var _honey: ResourceDef = load("res://data/resources/honey.tres")
var _wax: ResourceDef = load("res://data/resources/beeswax.tres")
var _candles: ResourceDef = load("res://data/resources/candles.tres")
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	_test_apiary_and_chandler()
	_test_field_help()
	_test_candles()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem


func _world(season: StringName, goods: Dictionary[ResourceDef, int] = {}) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(40, 40), goods)
	world.state.clock = GameClock.new(_clock_def)
	world.state.clock.total_hours = _hours_in(season)
	var rules := GameRulesDef.new()
	rules.candles = _candle_def
	rules.happiness = _happiness
	world.state.rules = rules
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	return world


## Noon on the first day of this season.
func _hours_in(season: StringName) -> float:
	var days := 0
	for entry: SeasonDef in _clock_def.season_catalog.seasons:
		if entry.id == season:
			return days * 24.0 + 12.0
		days += entry.length_days
	return 0.0


## A finished building with a worker assigned and already inside.
func _staffed(world: World, type: BuildingDef, cell: Vector2i) -> PlacedBuilding:
	var building := world.state.add_building(type, cell)
	var worker := world.system.spawn_worker_at(_unit, building.entrance_cell())
	world.state.assign_worker(worker, building)
	worker.state = Worker.State.AT_WORKPLACE
	return building


func _run(world: World, seconds: float) -> void:
	for i in roundi(seconds / 0.5):
		world.system.production.tick(0.5)


func _test_data() -> void:
	var rules: GameRulesDef = load("res://data/game_rules.tres")
	_check(rules.candles == _candle_def and _candle_def.resource == _candles, "the game uses the candle rules")
	_check(_honey.food_value > 0.0 and _wax.food_value == 0.0, "honey is food, wax is not")
	var catalog: BuildingCatalog = load("res://data/building_catalog.tres")
	_check(catalog.find(&"apiary") == _apiary and catalog.find(&"chandler") == _chandler, "both can be built")
	for id: String in ["storehouse", "large_storehouse"]:
		var store: BuildingDef = load("res://data/buildings/%s.tres" % id)
		_check(store.storage.has(_honey) and store.storage.has(_wax) and store.storage.has(_candles),
				"the %s holds honey, wax and candles" % id)


func _test_apiary_and_chandler() -> void:
	var world := _world(&"spring")
	var apiary := _staffed(world, _apiary, Vector2i(10, 10))
	_run(world, 90.0)
	_check(apiary.storage.get_amount(_honey) == 3 and apiary.storage.get_amount(_wax) == 3, "3 cycles: 3 honey, 3 wax")
	world.state.clock.total_hours = _hours_in(&"winter")
	_run(world, 90.0)
	_check(apiary.storage.get_amount(_honey) == 3, "nothing is made in winter")
	_check(apiary.status == _apiary.rest_status, "it says the bees are resting (%s)" % apiary.status)
	var chandler := _staffed(world, _chandler, Vector2i(20, 10))
	chandler.storage.add_produced(_wax, 4)
	_run(world, 60.0)
	_check(chandler.storage.get_amount(_candles) == 2, "4 wax made 2 candles, in winter too")


func _test_field_help() -> void:
	var world := _world(&"spring")
	var farm := world.state.add_building(_farm, Vector2i(10, 10))
	var near := Vector2i(13, 10)
	var far := Vector2i(10, 19)
	world.state.fields.add_cells(farm, [near, far] as Array[Vector2i])
	for cell: Vector2i in [near, far]:
		world.state.fields.plow(cell)
		world.state.fields.plant(cell, _wheat)
	var apiary := world.state.add_building(_apiary, Vector2i(14, 10))
	_check(Pollination.growth_factor(world.state, near) == 1.0, "an empty apiary helps nothing")
	var keeper := world.system.spawn_worker_at(_unit, apiary.entrance_cell())
	world.state.assign_worker(keeper, apiary)
	_check(is_equal_approx(Pollination.growth_factor(world.state, near), 1.25), "near: 25% faster")
	_check(Pollination.growth_factor(world.state, far) == 1.0, "far: no help")
	_staffed(world, _apiary, Vector2i(14, 13))
	_check(is_equal_approx(Pollination.growth_factor(world.state, near), 1.25), "two apiaries don't add up")
	world.state.fields.tick(48.0)
	var usual := 48.0 / (_wheat.grow_game_hours * _clock_def.seconds_per_game_hour)
	_check(is_equal_approx(world.state.fields.growth(far), usual), "the far tile grows as usual")
	_check(is_equal_approx(world.state.fields.growth(near), usual * 1.25), "the near tile grows faster")
	world.state.clock.total_hours = _hours_in(&"winter")
	_check(Pollination.growth_factor(world.state, near) == 1.0, "resting bees help nothing")
	_check(Pollination.reach_cells(_apiary, Vector2i(14, 10), 0).has(near), "the drawn reach covers the near tile")


func _test_candles() -> void:
	var world := _world(&"summer", {_candles: 2})
	var home := world.state.add_building(_house, Vector2i(4, 4))
	var empty := world.state.add_building(_house, Vector2i(14, 4))
	var person := world.system.spawn_worker_at(_unit, home.entrance_cell())
	person.home = home
	world.system.candles.on_new_day()
	_check(home.candle_days == 0 and world.state.stockpile.total(_candles) == 2, "no candles in summer")
	world.state.clock.total_hours = _hours_in(&"autumn")
	world.system.candles.on_new_day()
	_check(home.candle_days == 2 and world.state.stockpile.total(_candles) == 1, "a lived-in house lights one")
	_check(empty.candle_days == 0, "an empty house does not")
	world.system.happiness.refresh()
	_check(person.happiness_reasons.any(func(r: HappinessReason) -> bool: return r.text == "Candlelight"),
			"candlelight makes them happier")
	var saved := SaveBuildingSerializer.write(world.state, world.system)
	_check(saved.any(func(entry: Dictionary) -> bool: return entry.get("candle_days", 0) == 2), "the save keeps it")
	world.system.candles.on_new_day()
	_check(home.candle_days == 1 and world.state.stockpile.total(_candles) == 1, "it lasts two days")
	world.system.candles.on_new_day()
	_check(home.candle_days == 2 and world.state.stockpile.total(_candles) == 0, "then the next one is lit")
	world.system.candles.on_new_day()
	world.system.candles.on_new_day()
	_check(home.candle_days == 0 and not world.system.candles.has_light(home), "none left: the house is dark")


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + text)
