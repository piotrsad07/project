extends SceneTree
## Inn guests, travelling players, map pieces and their cache, customs from home, the old road,
## dyes, and all of it through a save.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_visitors.gd

var _failures: int = 0
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _numbers: VisitorsDef = _rules.visitors
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _clothes: ResourceDef = load("res://data/resources/clothes.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var stories: LifeStories


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_inn()
	_test_players()
	_test_map_pieces()
	_test_customs()
	_test_old_road()
	_test_dyes()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world(goods: Dictionary[ResourceDef, int] = {}) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(80, 60), goods)
	world.state.rules = _rules
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	return world


func _build(world: World, id: String, at: Vector2i) -> PlacedBuilding:
	return world.state.add_building(load("res://data/buildings/%s.tres" % id), at)


func _test_inn() -> void:
	var world := _world({_bread: 100})
	var visitors := world.stories.visitors
	_check(visitors.guest_beds() == 0, "no inn, no beds")
	_build(world, "inn", Vector2i(10, 10))
	_check(visitors.guest_beds() == 4, "the inn has four beds")
	var chance := _numbers.guest_chance
	_numbers.guest_chance = 1.0
	visitors.on_new_day()
	_check(world.state.treasury.silver >= _numbers.guest_silver, "guests pay")
	_check(world.state.stockpile.total(_bread) < 100, "guests eat")
	var poor := _world()
	_build(poor, "inn", Vector2i(10, 10))
	poor.stories.visitors.on_new_day()
	_check(poor.state.treasury.silver == 0, "no food, nobody pays")
	_numbers.guest_chance = chance


func _test_players() -> void:
	var world := _world({_bread: 100})
	var worker := world.system.spawn_worker_at(_unit, Vector2i(2, 16))
	world.stories.visitors.perform()
	_check(worker.moments.any(func(m: Dictionary) -> bool: return m["text"] == "The travelling players"), "a good evening")
	_check(world.state.stockpile.total(_bread) < 100, "the players eat")


func _test_map_pieces() -> void:
	var world := _world()
	var state := world.state
	state.treasury.add(1000)
	_check(not state.execute(BuyMapPieceCommand.new()), "nothing on offer yet")
	state.clock.total_hours = 2.0 * state.clock.def.hours_per_day + 10.0
	for i in _numbers.pieces_needed:
		state.visitors.offer_day = state.clock.day()
		_check(state.execute(BuyMapPieceCommand.new()), "buy piece %d" % (i + 1))
	var cache := state.visitors.cache
	_check(cache != VisitorState.NO_CACHE and state.map.get_tile(cache.x, cache.y) == MapData.Tile.RUIN, "a ruin appears")
	var silver := state.treasury.silver
	ExpeditionSystem.new(state, world.system).search({"cell": cache, "place": 0, "members": [] as Array[Worker]})
	_check(state.treasury.silver == silver + _numbers.cache_silver, "silver in the cache")
	_check(state.visitors.cache == VisitorState.NO_CACHE, "used up")


func _test_customs() -> void:
	var world := _world()
	var house := _build(world, "house", Vector2i(10, 10))
	WorkerProfiles.neutral_stats = false
	var catalog := _unit.traits
	var chance := catalog.custom_chance
	catalog.custom_chance = 1.0
	var person := world.system.make_newcomer(_unit, house)
	_check(person.traits.any(func(t: TraitDef) -> bool: return catalog.customs.has(t)), "a newcomer brings a custom")
	_check(catalog.find(&"perfectionists") != null, "a custom is found again by id")
	catalog.custom_chance = chance
	WorkerProfiles.neutral_stats = true


func _test_old_road() -> void:
	var world := _world({_stone: 50})
	var state := world.state
	var cells: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1)]
	for cell in cells:
		state.add_road(_numbers.broken_road, cell)
	_check(not state.execute(PlaceRoadCommand.new(_numbers.restored_road, Vector2i(5, 5))), "only over the broken road")
	_check(state.execute(PlaceRoadCommand.new(_numbers.restored_road, cells[0])), "mend one tile")
	_check(not state.visitors.road_open, "not whole yet")
	_check(state.execute(PlaceRoadCommand.new(_numbers.restored_road, cells[1])), "mend the last")
	_check(state.visitors.road_open and state.road_at(cells[1]) == _numbers.restored_road, "the road is open")
	_build(world, "inn", Vector2i(10, 10))
	_check(world.stories.visitors.guest_beds() == 4 + _numbers.road_guests, "more travellers")

	var fresh := GameState.new(MapData.new(80, 60))
	fresh.rules = _rules
	StartSetup._lay_old_road(fresh, Vector2i(40, 30))
	_check(fresh.has_road_of(_numbers.broken_road), "a new map gets the broken road")


func _test_dyes() -> void:
	var world := _world({_numbers.dye: 2, _clothes: 1})
	var house := _build(world, "house", Vector2i(10, 10))
	var worker := world.system.spawn_worker_at(_unit, Vector2i(2, 16))
	worker.age = 30
	worker.home = house
	worker.clothing_def = _rules.clothing
	ClothingSystem.dress(world.system.workers, world.state.stockpile)
	world.stories.visitors.on_new_day()
	_check(worker.moments.any(func(m: Dictionary) -> bool: return m["text"] == VisitorSystem.DYED_MOMENT), "dyed clothes")
	_check(world.state.visitors.painted.has(house.grid_position), "a painted door")
	_check(world.state.stockpile.total(_numbers.dye) == 0, "one dye each")
	world.system.happiness.refresh()
	_check(worker.happiness_reasons.any(func(r: HappinessReason) -> bool: return r.text == "A painted door"), "happier")


func _test_save() -> void:
	var state := VisitorState.new()
	state.pieces = 2
	state.offer_day = 6
	state.cache = Vector2i(-3, 7)
	state.road_open = true
	state.players_day = 4
	state.painted = [Vector2i(1, 2)]
	var loaded := VisitorState.new()
	loaded.read(JSON.parse_string(JSON.stringify(state.to_dictionary())))
	_check(loaded.to_dictionary() == state.to_dictionary(), "saved and read back")
	loaded.read({})
	_check(loaded.cache == VisitorState.NO_CACHE and loaded.painted.is_empty(), "old saves start empty")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		printerr("FAIL: ", label)
