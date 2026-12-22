extends SceneTree
## Winter warmth: lived-in houses burn charcoal first, then wood, once a day in winter; a house
## with no fuel is cold (slower work and walking) and tries again each hour; homeless settlers are
## cold in winter; nothing burns outside winter or in empty houses; the save keeps "cold"; the
## Village needs note warns.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_warmth.gd

var _failures: int = 0
var _def: WarmthDef = load("res://data/warmth.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _charcoal: ResourceDef = load("res://data/resources/charcoal.tres")
var _house: BuildingDef = _three_wood_house()
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_not_in_spring()
	_test_charcoal_before_wood()
	_test_cold_and_retry()
	_test_homeless_and_empty_house()
	_test_season_end()
	_test_save()
	_test_village_needs()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var warmth: WarmthSystem
	var house: PlacedBuilding


## The real house, pinned to 3 wood a day: these checks are about the rules, not the number
## in data/buildings/house.tres.
func _three_wood_house() -> BuildingDef:
	var house := load("res://data/buildings/house.tres").duplicate() as BuildingDef
	house.heat_per_day = 3
	return house


## A house with one resident, `goods` in a virtual warehouse, on winter day 1.
func _world(goods: Dictionary[ResourceDef, int], with_house: bool = true) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(20, 20), goods)
	world.state.clock = GameClock.new(_clock_def)
	_set_day(world, 10)
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.warmth = WarmthSystem.new(_def, world.state, world.system, _catalog)
	if with_house:
		world.house = world.state.add_building(_house, Vector2i(4, 4))
	world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	world.system.settle_homeless()
	return world


## Day 1 is spring; with 3-day seasons day 7 is autumn and day 10 winter.
func _set_day(world: World, day: int) -> void:
	world.state.clock.total_hours = (day - 1) * 24.0 + 1.0


func _test_not_in_spring() -> void:
	var world := _world({_wood: 10})
	_set_day(world, 1)
	world.warmth.on_new_day()
	_check(world.state.stockpile.total(_wood) == 10, "spring burns nothing")
	_check(not world.system.workers[0].is_cold, "nobody is cold in spring")


func _test_charcoal_before_wood() -> void:
	var world := _world({_wood: 10, _charcoal: 1})
	world.warmth.on_new_day()
	_check(world.state.stockpile.total(_charcoal) == 0, "charcoal burns first")
	_check(world.state.stockpile.total(_wood) == 10, "wood is kept while charcoal lasts")
	world.warmth.on_new_day()
	_check(world.state.stockpile.total(_wood) == 7, "a house burns 3 wood a day")
	_check(world.warmth.fuel_text(_house) == "3 wood or 1 charcoal", "fuel text: " + world.warmth.fuel_text(_house))


func _test_cold_and_retry() -> void:
	var world := _world({_wood: 2})
	var worker: Worker = world.system.workers[0]
	var work := worker.work_speed_multiplier()
	var walk := worker.walker.speed
	var went: Array[int] = []
	world.warmth.homes_went_cold.connect(func(count: int) -> void: went.append(count))
	world.warmth.on_new_day()
	_check(world.house.is_cold and world.house.status == "No firewood", "house without fuel is cold")
	_check(world.state.stockpile.total(_wood) == 2, "all or nothing")
	_check(is_equal_approx(worker.work_speed_multiplier(), work * _def.cold_work_multiplier), "cold work speed")
	_check(is_equal_approx(worker.walker.speed, walk * _def.cold_walk_multiplier), "cold walking speed")
	world.warmth.on_new_day()
	_check(went == [1], "signal only when a house turns cold")
	world.state.stockpile.add({_wood: 1} as Dictionary[ResourceDef, int])
	world.warmth.on_new_hour(0)
	_check(world.house.is_cold, "hour 0 is left to the daily burn")
	world.warmth.on_new_hour(5)
	_check(not world.house.is_cold and world.state.stockpile.total(_wood) == 0, "cold house heats when fuel arrives")
	_check(is_equal_approx(worker.work_speed_multiplier(), work), "warm again")
	world.warmth.on_new_hour(6)
	_check(not world.house.is_cold, "a heated house stays warm for the day")


func _test_homeless_and_empty_house() -> void:
	var world := _world({_wood: 10}, false)
	world.warmth.on_new_day()
	_check(world.system.workers[0].is_cold, "homeless are cold in winter")
	world = _world({_wood: 10})
	world.state.add_building(_house, Vector2i(12, 4))
	world.warmth.on_new_day()
	_check(world.state.stockpile.total(_wood) == 7, "an empty house burns nothing")


func _test_season_end() -> void:
	var world := _world({})
	world.warmth.on_new_day()
	_set_day(world, 13)
	world.warmth.on_new_day()
	_check(not world.house.is_cold and world.house.status == "", "spring warms every house")
	_check(not world.system.workers[0].is_cold, "and every settler")


func _test_save() -> void:
	var world := _world({})
	world.warmth.on_new_day()
	var data := SaveBuildingSerializer.write(world.state, world.system)
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = _catalog
	var loaded := SaveBuildingSerializer.apply(data, GameState.new(MapData.new(20, 20)), ctx)
	_check(loaded[0].is_cold, "cold is saved")
	data[0].erase("cold")
	loaded = SaveBuildingSerializer.apply(data, GameState.new(MapData.new(20, 20)), ctx)
	_check(not loaded[0].is_cold, "old saves load warm")


func _test_village_needs() -> void:
	var world := _world({})
	var needs := VillageNeeds.new()
	needs.setup(world.state, world.system, load("res://data/village_needs.tres"), load("res://data/hunger.tres"), _catalog)
	_set_day(world, 7)
	needs.set_warmth(world.warmth)
	_check(_has_line(needs, "winter_fuel"), "autumn warns about winter fuel")
	_check(world.warmth.shortfall_for_next_season() == 9, "3 days of 3 wood")
	_set_day(world, 10)
	world.warmth.on_new_day()
	needs.set_warmth(world.warmth)
	_check(_has_line(needs, "cold"), "cold homes are listed")


func _has_line(needs: VillageNeeds, key: String) -> bool:
	return needs.lines().any(func(line: VillageNeeds.Line) -> bool: return line.key == key)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", message)
