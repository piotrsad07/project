extends SceneTree
## Goods must survive load, unassign and demolish, and children take no jobs.
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_goods_safety.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _log_pile: BuildingDef = load("res://data/buildings/log_pile.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_load()
	_test_unassign()
	_test_demolish()
	_test_child()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + message)


func _make_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.terrain_catalog = load("res://data/terrain_catalog.tres")
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = load("res://data/game_clock.tres")
	ctx.hunger_def = load("res://data/hunger.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	return ctx


func _make_session(ctx: SaveContext) -> GameSession:
	var settings: MapSettings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	settings.width = 40
	settings.height = 40
	var map := MapGenerator.generate(settings)
	for x in range(3, 36):
		for y in range(3, 36):
			map.set_tile(x, y, MapData.Tile.GRASS)
	var session := GameSession.new()
	session.settings = settings
	session.state = GameState.new(map)
	session.state.rules = ctx.game_rules
	session.state.clock = GameClock.new(ctx.clock_def)
	session.pathfinding = PathfindingService.new(session.state, ctx.terrain_catalog)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, ctx.path_wear_def)
	session.worker_system.wear = session.path_wear
	session.hunger_system = HungerSystem.new(ctx.hunger_def, session.state.clock.def.seconds_per_game_hour)
	return session


func _carry(worker: Worker, amount: int) -> void:
	worker.carried_resource = _wood
	worker.carried_amount = amount


## All wood anywhere: in buildings and piles, and in hands.
func _all_wood(session: GameSession) -> int:
	var sum := 0
	for building in session.state.buildings:
		sum += building.storage.get_amount(_wood)
	for worker in session.worker_system.workers:
		if worker.carried_resource == _wood:
			sum += worker.carried_amount
	return sum


func _run(session: GameSession, steps: int) -> void:
	for i in steps:
		session.worker_system.tick(0.05)
		session.worker_system.move_workers(0.05)


func _test_load() -> void:
	var ctx := _make_context()
	var session := _make_session(ctx)
	var state := session.state
	var system := session.worker_system
	var store := state.add_building(_storehouse, Vector2i(18, 18))
	var cutter_hut := state.add_building(_woodcutter, Vector2i(10, 26))
	var farm := state.add_building(_farmhouse, Vector2i(26, 10))
	var hauler := system.spawn_worker_at(_unit, Vector2i(30, 30))
	_carry(hauler, 4)
	var farmer := system.spawn_worker_at(_unit, farm.entrance_cell())
	state.assign_worker(farmer, farm)
	_carry(farmer, 3)
	var cutter := system.spawn_worker_at(_unit, cutter_hut.entrance_cell())
	state.assign_worker(cutter, cutter_hut)
	cutter.log_pile = state.add_pile(_log_pile, Vector2i(14, 30), 0, {_wood: 6}, cutter)

	var loaded := SaveLoadService.from_dictionary(SaveLoadService.to_dictionary(session, ctx), ctx)
	_check(loaded != null, "load returned a session")
	if loaded == null:
		return
	_check(_all_wood(loaded) == 13, "load keeps all wood, got %d" % _all_wood(loaded))
	_check(loaded.state.stockpile.total(_wood) == 7, "carried wood goes to the warehouse on load")
	for worker in loaded.worker_system.workers:
		_check(worker.carried_amount == 0, "nobody is left holding goods")
	_run(loaded, 2000)
	_check(loaded.state.building_at(Vector2i(14, 30)) == null, "the woodcutter empties the loaded log pile")
	_check(_all_wood(loaded) >= 13, "no wood is lost while playing on, got %d" % _all_wood(loaded))
	_check(store.storage.get_amount(_wood) == 0, "the saved session is untouched")


func _test_unassign() -> void:
	var session := _make_session(_make_context())
	var state := session.state
	var farm := state.add_building(_farmhouse, Vector2i(26, 10))
	var farmer := session.worker_system.spawn_worker_at(_unit, farm.entrance_cell())
	state.assign_worker(farmer, farm)
	_carry(farmer, 3)
	state.unassign_worker(farmer)   # no warehouse, so a ground pile
	_check(farmer.carried_amount == 0 and _all_wood(session) == 3, "unassign without a warehouse drops a pile")


func _test_demolish() -> void:
	var session := _make_session(_make_context())
	var state := session.state
	var store := state.add_building(_storehouse, Vector2i(18, 18))
	store.storage.deposit(_wood, 20)
	state.add_building(_storehouse, Vector2i(28, 28))
	var hauler := session.worker_system.spawn_worker_at(_unit, Vector2i(30, 5))
	session.worker_system.board.post_haul(store, state.buildings[1], _wood, 5)
	_check(hauler.try_claim(session.worker_system.board, session.pathfinding), "setup: hauler takes the job")
	for i in 2000:
		if hauler.state == Worker.State.TO_TARGET:
			break
		hauler.tick_task(0.05)
		session.worker_system.move_workers(0.05)
	_check(hauler.carried_amount == 5, "setup: hauler carries goods out of the warehouse")
	_check(state.execute(DemolishBuildingCommand.new(store.grid_position)), "demolish runs")
	_check(_all_wood(session) >= 20, "demolish keeps carried goods, got %d" % _all_wood(session))


func _test_child() -> void:
	var session := _make_session(_make_context())
	var farm := session.state.add_building(_farmhouse, Vector2i(26, 10))
	var child := session.worker_system.spawn_worker_at(_unit, farm.entrance_cell())
	child.age = 0
	_check(not session.state.execute(AssignWorkerCommand.new(child, farm)), "a child gets no job")
