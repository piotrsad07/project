extends SceneTree
## Village ranks: what locks, how the village grows, the goal line, saving and old saves.

var _failed := 0
var _catalog: RankCatalog = load("res://data/rank_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _tavern: BuildingDef = load("res://data/buildings/tavern.tres")
var _well: BuildingDef = load("res://data/buildings/well.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")


func _init() -> void:
	WorkerProfiles.neutral_stats = true
	_test_locks()
	_test_growing()
	_test_saved_and_old_saves()
	print("FAILED: %d" % _failed if _failed > 0 else "test_village_ranks PASSED")
	quit(1 if _failed > 0 else 0)


func _make_state() -> GameState:
	var state := GameState.new(MapData.new(48, 48))
	state.rules = _rules
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	return state


func _make_system(state: GameState) -> WorkerSystem:
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	system.set_hunger_def(load("res://data/hunger.tres"))
	return system


func _test_locks() -> void:
	var free := _make_state()
	_check(free.ranks.lock_for(_tavern) == null and free.ranks.has_reached(&"town"), "no catalog, nothing locked")
	var state := _make_state()
	state.ranks.catalog = _catalog
	_check(state.ranks.current().id == &"hamlet", "a new village is a hamlet")
	_check(state.ranks.lock_for(_tavern).id == &"village", "the tavern waits for a village")
	_check(state.ranks.lock_for(_house) == null, "houses are never locked")
	_check(not state.can_place(_tavern, Vector2i(5, 5)) and state.can_place(_house, Vector2i(5, 5)), "can_place follows")
	_check(not state.execute(ToggleCharterCommand.new(&"thrift")), "no charter in a hamlet")


func _test_growing() -> void:
	var state := _make_state()
	state.ranks.catalog = _catalog
	var system := _make_system(state)
	var reached: Array[StringName] = []
	state.ranks.promoted.connect(func(rank: RankDef) -> void: reached.append(rank.id))
	var store := state.add_building(_storehouse, Vector2i(2, 2))
	var houses: Array[PlacedBuilding] = []
	for i in 6:
		houses.append(state.add_building(_house, Vector2i(2 + i * 5, 10)))
	for i in 8:
		var worker := system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(2 + i, 20))
		worker.home = houses[int(i / 2.0)]
	state.ranks.check(system)
	_check(reached.is_empty(), "no food, no village")
	_check(state.ranks.goal_text(system) == "Village: 0 of 40 meals", "goal: %s" % state.ranks.goal_text(system))
	store.storage.deposit(_bread, 200)
	system.tick(1.1)
	_check(reached == [&"village"] and state.ranks.has_reached(&"village"), "a village")
	_check(state.ranks.lock_for(_tavern) == null and state.execute(ToggleCharterCommand.new(&"thrift")), "tavern and charter open")
	store.storage.reserve_take(_bread, 200)
	system.workers[0].home = null
	state.ranks.check(system)
	_check(state.ranks.current().id == &"village", "a rank is never lost")
	for i in 8:
		system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(2 + i, 24))
	for worker in system.workers:
		worker.happiness = 70
	state.add_building(_tavern, Vector2i(2, 30))
	state.ranks.check(system)
	_check(state.ranks.goal_text(system) == "Town: build a Well", "goal: %s" % state.ranks.goal_text(system))
	state.add_building(_well, Vector2i(10, 30))
	state.ranks.check(system)
	_check(reached == [&"village", &"town"] and state.ranks.next() == null, "a town")
	_check(state.ranks.goal_text(system) == _catalog.final_goal_text, "then the Great Hall")
	state.life.won = true
	_check(state.ranks.goal_text(system) == "", "and after winning, nothing")


func _test_saved_and_old_saves() -> void:
	var state := _make_state()
	state.ranks.catalog = _catalog
	state.ranks.read("village")
	_check(state.ranks.current().id == &"village" and state.ranks.write() == "village", "saved and read")
	state.ranks.read("nonsense")
	_check(state.ranks.current().id == &"hamlet", "an unknown rank is a hamlet")
	var system := _make_system(state)
	state.ranks.adopt(system)
	_check(state.ranks.current().id == &"hamlet", "an old save with nothing special")
	state.life.charter.append(&"thrift")
	state.ranks.adopt(system)
	_check(state.ranks.current().id == &"village", "a charter rule keeps the village")
	state.add_building(load("res://data/buildings/statue.tres"), Vector2i(5, 5))
	state.ranks.adopt(system)
	_check(state.ranks.current().id == &"town", "a statue keeps the town")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)
