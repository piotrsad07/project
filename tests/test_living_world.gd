extends SceneTree
## You are not the chosen one: stranger prices and haggling, shortages and rivals, thieves,
## neighbours who ask and help, a fallen village and a new one, and saving all of it.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_living_world.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _goods: ResourceCatalog = load("res://data/resource_catalog.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var paths: PathfindingService
	var stories: LifeStories
	var market: Market


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_prices()
	_test_thieves()
	_test_neighbours()
	_test_fall()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	world.state = GameState.new(MapGenerator.generate(settings))
	world.state.rules = load("res://data/game_rules.tres")
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.state.map_settings = settings
	world.paths = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.paths)
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	world.market = Market.new(world.state.rules.market, load("res://data/hunger.tres"), _goods, world.system)
	return world


func _store(world: World, goods: Dictionary[ResourceDef, int]) -> void:
	var type: BuildingDef = load("res://data/buildings/storehouse.tres")
	var middle := world.state.map.rect().get_center()
	world.state.add_building(type, world.state.find_building_spot(type, middle))
	world.state.stockpile.add(goods)


func _test_prices() -> void:
	var world := _world()
	var state := world.state
	var numbers := state.rules.market
	var wood := _goods.find(&"wood")
	_check(is_equal_approx(Market.sell_share(numbers, state), 0.6) and is_equal_approx(Market.buy_share(numbers, state), 1.4), "strangers get bad prices")
	state.market.trade_days = numbers.known_after_trades
	_check(is_equal_approx(Market.sell_share(numbers, state), 0.75), "three market days earn a name")
	state.market.trade_days = 0
	state.legacy.known_for = "bread"
	_check(Market.known(numbers, state), "renown is a name too")
	var place := state.region.places[0]
	place.short_of = wood.id
	_check(Market.price_factor(state, wood) > 1.0, "a shortage raises the price")
	place.short_of = &""
	state.region.built[String(wood.id)] = place.id
	_check(Market.sale_factor(state, wood) < 1.0 and Market.price_factor(state, wood) == 1.0, "a rival only lowers what you get")
	state.ranks.read("village")
	_store(world, {})
	state.clock.total_hours = float(state.clock.def.hours_per_day * (numbers.every_days - 1) + 10)
	_check(world.market.is_open(state), "the merchant is here")
	for i in 40:
		if not world.market.haggle_problem(state).is_empty():
			break
		state.execute(HaggleCommand.new(world.market))
	_check(state.market.haggle <= numbers.haggle_best and state.market.haggle_failures <= numbers.haggle_fails, "haggling has limits")
	_check(state.market.haggle_tries > 0, "haggling was tried")


func _test_thieves() -> void:
	var world := _world()
	var state := world.state
	var thieves := world.stories.thieves
	_check(thieves.chance(600.0) > thieves.chance(200.0), "the rich are picked more often")
	var alone := thieves.chance(600.0)
	for i in 5:
		world.system.spawn_worker_at(_unit, state.map.rect().get_center())
	_check(thieves.chance(600.0) < alone, "more adults guard better")
	state.treasury.add(100)
	_store(world, {_goods.find(&"wood"): 50})
	thieves.rob()
	_check(state.stockpile.total(_goods.find(&"wood")) == 40 and state.treasury.silver == 80, "a fifth is taken")


func _test_neighbours() -> void:
	var world := _world()
	var state := world.state
	var aid := world.stories.aid
	aid.def = aid.def.duplicate()
	var place := state.region.places[0]
	var wanted := _goods.find(place.wants[0])
	_store(world, {wanted: 40})
	state.region.request = {"place": place.id, "good": String(wanted.id), "amount": 15}
	state.letters.catalog = load("res://data/letter_catalog.tres")
	state.clock.total_hours = 12.0
	_check(state.letters.update(state.clock) and state.letters.waiting().id == NeighbourAid.LETTER, "the request arrives as a letter")
	_check(state.execute(AnswerLetterCommand.new(0, world.system, world.paths, _unit)), "it can be answered")
	_check(place.opinion == 1 and state.stockpile.total(wanted) == 25 and state.region.request.is_empty(), "giving is remembered")
	world.system.spawn_worker_at(_unit, state.map.rect().get_center())
	state.stockpile.spend({wanted: 25})
	var bread := _goods.find(&"bread")
	state.stockpile.spend({bread: state.stockpile.total(bread)})
	aid.def.help_chance = 0.0
	aid.on_new_day()
	_check(state.stockpile.total(bread) > 0 and place.opinion == 0, "a friend sends food to the starving")


func _test_fall() -> void:
	var world := _world()
	var state := world.state
	_store(world, {_goods.find(&"wood"): 50})
	var found := FoundVillageCommand.new(world.system, world.paths)
	_check(not state.execute(found), "no new village while yours lives")
	state.treasury.add(30)
	world.stories.fall.on_new_day()
	_check(state.region.fallen != 0, "an empty village has fallen")
	var cell: Variant = FoundVillageCommand.new_cell(state)
	_check(state.execute(found), "a new one can be founded")
	_check(state.region.fallen == 0 and state.world.owns(cell) and state.region.home == cell, "on land next door")
	_check(world.system.workers.size() == 4 and state.treasury.silver == 0, "with four settlers and no silver")
	_check(not state.nature.own_ruins.is_empty(), "the old village is ruins")
	var size := Vector2i(state.map_settings.width, state.map_settings.height)
	var land := Rect2i(cell * size, size)
	_check(world.system.workers.all(func(w: Worker) -> bool: return land.has_point(w.tile)), "they stand on the new land")


func _test_save() -> void:
	var region := RegionState.new()
	region.built = {"planks": 2}
	region.fallen = 7
	region.request = {"place": 1, "good": "wood", "amount": 15}
	region.aid_day = 3
	region.home = Vector2i(1, 0)
	var copy := RegionState.new()
	copy.read(JSON.parse_string(JSON.stringify(region.to_dictionary())))
	_check(copy.built == region.built and copy.fallen == 7 and copy.aid_day == 3 and copy.home == region.home and int(copy.request["amount"]) == 15, "the region is saved")
	var market := MarketState.new()
	market.trade_days = 2
	market.haggle_day = 3
	market.haggle = -0.07
	market.haggle_failures = 1
	var again := MarketState.new()
	again.read(JSON.parse_string(JSON.stringify(market.to_dictionary())), _goods.find)
	_check(again.trade_days == 2 and again.haggle_day == 3 and is_equal_approx(again.haggle, -0.07) and again.haggle_failures == 1, "market memory is saved")


func _check(passed: bool, what: String) -> void:
	print(("PASS " if passed else "FAIL ") + what)
	if not passed:
		_failures += 1
