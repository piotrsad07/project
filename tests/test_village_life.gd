extends SceneTree
## Food rot, hunting, wishes, the charter, place names, old age, the Great Hall and saving.

var _failed := 0


func _init() -> void:
	var rules: GameRulesDef = load("res://data/game_rules.tres")
	var life: LifeDef = rules.life
	var storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
	var bread: ResourceDef = load("res://data/resources/bread.tres")
	var berries: ResourceDef = load("res://data/resources/berries.tres")
	var state := GameState.new(MapData.new(24, 24))
	state.rules = rules
	var store := state.add_building(storehouse, Vector2i(2, 2))
	store.storage.deposit(bread, 100)
	Spoilage.on_new_day(state, life)
	_check(store.storage.available_to_take(bread) == 95, "5%% rots (%d left)" % store.storage.available_to_take(bread))
	state.life.cats = 1
	_check(Spoilage.rate(state, life) < life.spoil_per_day, "a cat slows the rot")
	state.add_building(load("res://data/buildings/cellar.tres"), Vector2i(10, 2))
	_check(Spoilage.rate(state, life) < 0.015, "a cellar too")

	var rng := RandomNumberGenerator.new()
	Wildlife.populate(state, 5, rng)
	_check(state.life.animals.size() == 5, "animals appear")
	_check(Wildlife.hunt(state, Vector2i(12, 12), 40) and state.life.animals.size() == 4, "one is hunted")
	_check(not Wildlife.hunt(state, Vector2i(500, 500), 3), "none far away")

	var fisher: BuildingDef = load("res://data/buildings/fisher_hut.tres")
	_check(not state.can_place(fisher, Vector2i(15, 15)), "no fisher's hut without water")
	state.map.set_tile(18, 15, MapData.Tile.WATER)
	_check(state.can_place(fisher, Vector2i(15, 15)), "a fisher's hut beside water")

	state.life.wishes.append({"id": 0, "who": "Odette", "resource": "berries", "amount": 10})
	_check(not state.execute(GrantWishCommand.new(0)), "no berries, no wish")
	store.storage.deposit(berries, 12)
	_check(state.execute(GrantWishCommand.new(0)) and state.life.wishes.is_empty(), "the wish is granted")
	_check(store.storage.available_to_take(berries) == 2, "and paid for")

	_check(state.execute(ToggleCharterCommand.new(&"thrift")) and state.life.charter.has(&"thrift"), "rule on")
	_check(not state.execute(ToggleCharterCommand.new(&"nonsense")), "unknown rule refused")
	state.execute(NamePlaceCommand.new(Vector2i(3, 9), "  Old Ford  "))
	_check(state.life.places[Vector2i(3, 9)] == "Old Ford", "place named")

	var copy := VillageLifeState.new()
	copy.read(JSON.parse_string(JSON.stringify(state.life.to_dictionary())))
	_check(copy.places == state.life.places and copy.animals == state.life.animals \
			and copy.charter == state.life.charter and copy.cats == 1, "it all survives saving")

	var paths := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, paths)
	_check(is_equal_approx(system.life.hunger_multiplier(), 0.8), "thrift slows hunger")
	var ale: ResourceDef = load("res://data/resources/ale.tres")
	_check(not system.life._can_be_had(ale), "nobody wishes for ale the village can't make")
	state.add_building(load("res://data/buildings/brewery.tres"), Vector2i(2, 8))
	_check(system.life._can_be_had(ale), "with a brewery they may")
	var worker := system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(8, 8))
	worker.age = 200
	var removed: Array[Worker] = []
	system.worker_removed.connect(func(who: Worker) -> void: removed.append(who))
	for day in 300:
		state.clock.total_hours += 24.0
		system.life.tick(0.1)
		if not removed.is_empty():
			break
	_check(removed == [worker] and system.workers.is_empty(), "old age takes them")
	_check(state.life.memorials.size() == 1, "and they are remembered")

	var hall := state.add_construction_site(load("res://data/buildings/great_hall.tres"), Vector2i(10, 8))
	state.finish_construction(hall)
	_check(state.life.won, "the Great Banner Hall wins")
	print("FAILED: %d" % _failed if _failed > 0 else "test_village_life PASSED")
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)
