extends SceneTree
## Outposts and their caravans: setting up, digging, hauling, ambushes, recall and saving.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_caravans.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")


class World:
	var state: GameState
	var system: WorkerSystem
	var stories: LifeStories
	var caravans: CaravanSystem
	var spot: Vector2i
	var kind: OutpostDef


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_outpost_and_haul()
	_test_ambush()
	_test_recall_and_save()
	_test_trade()
	_test_raid()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A village of six with a storehouse, food, materials and a scouted outpost spot.
func _world() -> World:
	var world := World.new()
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	world.state = GameState.new(MapGenerator.generate(settings))
	world.state.rules = load("res://data/game_rules.tres")
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.state.map_settings = settings
	var paths := PathfindingService.new(world.state, load("res://data/terrain_catalog.tres"))
	world.system = WorkerSystem.new(world.state, paths)
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	world.caravans = world.stories.caravans
	world.caravans.rng.seed = 5
	for i in 6:
		world.system.spawn_worker_at(_unit, world.state.map.rect().get_center())
		world.system.workers[i].age = 25
	var home: Vector2i = world.state.map.rect().get_center() + Vector2i(3, 3)
	var store: BuildingDef = load("res://data/buildings/storehouse.tres")
	world.state.add_building(store, world.state.find_building_spot(store, home), 0)
	_give(world, &"wood", 60)
	_give(world, &"plank", 40)
	_give(world, &"bread", 60)
	world.spot = world.caravans.sites().keys()[0]
	world.kind = world.caravans.sites()[world.spot]
	world.state.world.mark_scouted(world.spot)
	return world


func _give(world: World, id: StringName, amount: int) -> void:
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	world.state.stockpile.add({catalog.find(id): amount} as Dictionary[ResourceDef, int])


func _ids(world: World, count: int) -> Array:
	return world.system.workers.slice(0, count).map(func(w: Worker) -> int: return w.settler_id)


func _pass_hours(world: World, hours: int) -> void:
	world.state.clock.total_hours += hours
	world.caravans._on_hour_changed()


func _test_outpost_and_haul() -> void:
	var world := _world()
	_check(world.caravans.sites().size() == 4, "four spots")
	_check(world.caravans.found_problem(world.spot, _ids(world, 6)) != "", "too many")
	var sword: ResourceDef = load("res://data/resources/sword.tres")
	world.system.workers[0].weapon = sword
	var wood := world.state.stockpile.total(load("res://data/resources/wood.tres"))
	_check(world.state.execute(FoundOutpostCommand.new(world.caravans, world.spot, _ids(world, 2))), "founded")
	_check(world.system.workers.size() == 4 and world.caravans.away_count() == 2, "they left but count")
	_check(world.state.stockpile.total(load("res://data/resources/wood.tres")) < wood, "paid")
	var outpost := world.caravans.outpost_at(world.spot)
	_check(outpost["members"][0].weapon == sword, "took the sword")
	_pass_hours(world, 200)
	world.state.clock.total_hours = world.state.clock.def.hours_per_day * 14.0 + 10.0   # day 15
	world.caravans.on_new_day()
	_check(world.caravans.trips.size() == 1 and outpost["stock"] < 1.0, "a caravan left")
	var silver := world.state.treasury.silver
	var before := _stored(world)
	_pass_hours(world, 200)
	_check(world.caravans.trips.is_empty(), "it arrived")
	_check(_stored(world) > before or world.state.treasury.silver > silver, "with goods")


func _stored(world: World) -> int:
	var total := 0
	for resource in (load("res://data/resource_catalog.tres") as ResourceCatalog).resources:
		total += world.state.stockpile.total(resource)
	return total


func _test_ambush() -> void:
	var world := _world()
	world.state.execute(FoundOutpostCommand.new(world.caravans, world.spot, _ids(world, 1)))
	world.state.bandits.camp = Vector2i(1, 1)
	world.caravans.def = world.caravans.def.duplicate()
	world.caravans.def.ambush_chance = 1.0
	world.caravans.def.ambushers_min = 12
	world.caravans.def.ambushers_max = 12
	world.caravans._send("haul", world.spot, [] as Array[Worker], {"silver": 30})
	var silver := world.state.treasury.silver
	_pass_hours(world, 200)
	_check(world.state.treasury.silver == silver and world.state.bandits.chest.get("silver", 0) == 30, "robbed")
	_check(world.caravans.away_count() <= 1, "the guard may have fallen")


func _test_recall_and_save() -> void:
	var world := _world()
	world.state.execute(FoundOutpostCommand.new(world.caravans, world.spot, _ids(world, 2)))
	var saved := SaveStoriesSerializer.write(world.stories, world.state)
	var other := _world()
	var ctx := SaveContext.new()
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	var json: Dictionary = JSON.parse_string(JSON.stringify(saved))
	_check(SaveValidator.is_well_formed({"stories": json}), "valid")
	SaveStoriesSerializer.apply(json, other.stories, other.state, other.state.buildings, other.system, ctx)
	_check(other.caravans.away_count() == 2 and not other.caravans.outpost_at(world.spot).is_empty(), "loaded")
	_check(world.state.execute(RecallOutpostCommand.new(world.caravans, world.spot)), "recalled")
	_pass_hours(world, 200)
	_check(world.system.workers.size() == 6 and world.caravans.away_count() == 0, "everyone home")


func _test_trade() -> void:
	var world := _world()
	var caravans := world.caravans
	var place := world.state.region.places[0]
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	_give(world, &"wood", 200)
	for opinion in [-4, 0, 3]:
		place.opinion = opinion
		for good in caravans.village_goods(place):
			_check(caravans.sell_price(place, good) <= caravans.buy_price(place, good), "no profit selling back")
	place.opinion = 0
	var give: Dictionary[ResourceDef, int] = {wood: 90}
	var none: Dictionary[ResourceDef, int] = {}
	var silver := world.state.treasury.silver
	var expected := caravans.balance(place, give, none)
	_check(world.state.execute(SendCaravanCommand.new(caravans, place.id, give, none, _ids(world, 2))), "sent")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveStoriesSerializer.write(world.stories, world.state)))
	_check(SaveValidator.is_well_formed({"stories": saved}), "trade saves")
	_pass_hours(world, 300)
	_check(place.opinion == 1, "trade pleases them")
	_pass_hours(world, 300)
	_check(world.state.treasury.silver == silver + expected and world.system.workers.size() == 6, "paid and home")
	place.opinion = -6
	_check(caravans.trade_problem(place.id, give, none, _ids(world, 1)) != "", "war means no trade")


func _test_raid() -> void:
	var world := _world()
	var caravans := world.caravans
	caravans.def = caravans.def.duplicate()
	caravans.def.their_chance = 1.0
	caravans.def.guards_min = 1
	caravans.def.guards_max = 1
	caravans.on_new_day()
	_check(caravans.theirs.size() == 1, "a neighbour caravan set out")
	var place := world.state.region.place(caravans.theirs[0]["from"])
	var ids := _ids(world, 4)
	_check(caravans.raid_problem(place.id, ids) != "", "unarmed can't raid")
	for i in 4:
		world.system.workers[i].weapon = load("res://data/resources/sword.tres")
	_check(caravans.raid_odds(place.id, ids) > 50, "good odds against one guard")
	var silver := world.state.treasury.silver
	_check(world.state.execute(RaidCaravanCommand.new(caravans, place.id, ids)), "raiders left")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveStoriesSerializer.write(world.stories, world.state)))
	_check(SaveValidator.is_well_formed({"stories": saved}), "raid saves")
	_pass_hours(world, 300)
	_check(place.opinion == -2 and caravans.theirs.is_empty(), "they remember")
	_pass_hours(world, 300)
	_check(world.state.treasury.silver > silver and caravans.away_count() == 0, "loot came home")


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failures += 1
		print("FAILED: ", what)
