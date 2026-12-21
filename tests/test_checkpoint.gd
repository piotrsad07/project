extends SceneTree
## 10-minute checkpoint: a real start (start_settings, a fixed seed, the real systems) with a
## scripted staffed settlement runs 600 s of game time at 1x. Checks: nobody stuck on one task
## for over 20 s, wood and berries go up, nobody hungry for over 60 s while food is in storage,
## and halfway the game is saved, loaded into a fresh session and keeps running.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_checkpoint.gd

const SEED := 12345
const TOTAL_SECONDS := 600.0
const HALF_SECONDS := 300.0
const REAL_DT := 0.05
const STUCK_LIMIT := 20.0
const HUNGRY_LIMIT := 60.0
const MIN_EATING_STARTS := 1  ## at least this many times a worker must reach EATING
const MIN_HUNGER_FLOOR := 0.0  ## the lowest hunger seen must stay above this

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _start: StartSettings = load("res://data/start_settings.tres")
var _hunger_def: HungerDef = load("res://data/hunger.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _ctx: SaveContext

## Per worker: {sig, since, hungry_since}. Reset after loading (new Worker objects).
var _track: Dictionary = {}
var _game_time: float = 0.0
var _stuck_reports: Array[String] = []
var _hungry_reports: Array[String] = []
var _min_hunger: float = 1000.0
var _eating_starts: int = 0
var _pile_door: Vector2i
var _placed: Array[PlacedBuilding] = []


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_ctx = _make_context()
	var session := _make_session()
	_script_settlement(session)
	var wood_start := session.state.stockpile.total(_wood)
	var berries_start := session.state.stockpile.total(_berries)
	print("  start: %d workers, wood %d, berries %d" % [session.worker_system.workers.size(), wood_start, berries_start])
	_check(session.worker_system.workers.size() >= 4, "(setup) the settlement has workers")

	_run(session, HALF_SECONDS)
	_report_phase("first half", session)
	var data := SaveLoadService.to_dictionary(session, _ctx)
	var before := _snapshot(session)
	# Loading puts goods held in workers' hands into the warehouse.
	for worker in session.worker_system.workers:
		if worker.carried_resource == _wood:
			before["wood"] += worker.carried_amount
		elif worker.carried_resource == _berries:
			before["berries"] += worker.carried_amount
	var loaded := SaveLoadService.from_dictionary(data, _ctx)
	_check(loaded != null, "the halfway save loads")
	if loaded == null:
		_finish()
		return
	_check(_snapshot(loaded) == before, "the loaded game matches the saved one (%s)" % str(before))
	_track.clear()
	_run(loaded, TOTAL_SECONDS - HALF_SECONDS)
	_report_phase("second half (loaded)", loaded)

	var wood_end := loaded.state.stockpile.total(_wood)
	var berries_end := loaded.state.stockpile.total(_berries)
	print("  end: wood %d (start %d), berries %d (start %d), workers %d, min hunger %.1f" % [wood_end, wood_start, berries_end, berries_start, loaded.worker_system.workers.size(), _min_hunger])
	_check(wood_end > wood_start, "wood in the stock went up (%d -> %d)" % [wood_start, wood_end])
	_check(berries_end > berries_start, "berries in the stock went up (%d -> %d)" % [berries_start, berries_end])
	_check(_stuck_reports.is_empty(), "nobody stuck on a task for over %d s %s" % [int(STUCK_LIMIT), str(_stuck_reports)])
	_check(_hungry_reports.is_empty(), "nobody hungry for over %d s with food in storage %s" % [int(HUNGRY_LIMIT), str(_hungry_reports)])
	print("  observed: min hunger %.2f, EATING started %d times" % [_min_hunger, _eating_starts])
	_check(_eating_starts >= MIN_EATING_STARTS, "at least one worker reached EATING (%d times)" % _eating_starts)
	_check(_min_hunger > MIN_HUNGER_FLOOR, "the lowest hunger stays above %.0f (%.2f)" % [MIN_HUNGER_FLOOR, _min_hunger])
	_finish()


func _finish() -> void:
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.terrain_catalog = _terrain
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = _clock_def
	ctx.hunger_def = _hunger_def
	return ctx


## Builds the real systems like Main does, on a map with a fixed seed.
func _make_session() -> GameSession:
	var session := GameSession.new()
	var settings := (load("res://data/default_map_settings.tres") as MapSettings).duplicate() as MapSettings
	settings.map_seed = SEED
	# The settlement below is laid out by hand for this seed's map without lakes (lakes flood
	# bushes, which moves the whole layout), so this test keeps lakes off. Lakes: test_map_generator.
	settings.lake_count = 0
	session.settings = settings
	session.state = GameState.new(MapGenerator.generate(settings))
	session.state.rules = _ctx.game_rules
	session.state.clock = GameClock.new(_clock_def)
	session.pathfinding = PathfindingService.new(session.state, _terrain)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.worker_system.set_hunger_def(_hunger_def)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, _ctx.path_wear_def)
	session.worker_system.wear = session.path_wear
	session.hunger_system = HungerSystem.new(_hunger_def, _clock_def.seconds_per_game_hour)
	_place_starting_pile(session)
	return session


func _place_starting_pile(session: GameSession) -> void:
	var map := session.state.map
	var middle := Vector2i(int(map.width / 2.0), int(map.height / 2.0))
	var spot: Variant = session.state.find_building_spot(_start.starting_pile, middle)
	var pile := session.state.add_pile(_start.starting_pile, spot as Vector2i, 0, _start.starting_amounts)
	_pile_door = pile.entrance_cell()
	var placed := 0
	var radius := 0
	while placed < _start.starting_workers and radius < 12:
		for dx in range(-radius, radius + 1):
			var tile := pile.entrance_cell() + Vector2i(dx, radius)
			if placed < _start.starting_workers and session.pathfinding.is_walkable(tile) and dx % 2 == 0:
				session.worker_system.spawn_worker_at(_start.starting_worker_unit, tile)
				placed += 1
		radius += 1


## A storehouse, 2 houses, woodcutter, forester and forager hut near the bush closest to the
## middle of the map; workers are assigned to the three workplaces.
func _script_settlement(session: GameSession) -> void:
	var state := session.state
	var anchor := _nearest_to_middle(state.map, MapData.Tile.BERRY_BUSH)
	_check(anchor != Vector2i(-1, -1), "(setup) the seed has bushes")
	var forager_hut := _place(session, "forager_hut", anchor)
	var woodcutter := _place(session, "woodcutter", _nearest_tile(state.map, MapData.Tile.TREE, anchor))
	var forester := _place(session, "forester", anchor + Vector2i(0, 5))
	_place(session, "storehouse", anchor + Vector2i(4, 4))
	_place(session, "house", anchor + Vector2i(-5, 3))
	_place(session, "house", anchor + Vector2i(-5, 6))
	var pool: Array[Worker] = []
	pool.assign(session.worker_system.workers)
	for building in [woodcutter, forester, forager_hut]:
		if not pool.is_empty() and building != null:
			state.execute(AssignWorkerCommand.new(pool.pop_back(), building))


func _place(session: GameSession, id: String, near: Vector2i) -> PlacedBuilding:
	var type: BuildingDef = load("res://data/buildings/%s.tres" % id)
	for radius in range(0, 30):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var building := _try_place(session, type, near + Vector2i(dx, dy))
				if building != null:
					return building
	_check(false, "(setup) room for the %s" % id)
	return null


## Places the building only if its door is walkable from the pile and every earlier building's
## door still is afterwards (otherwise it is removed again).
func _try_place(session: GameSession, type: BuildingDef, corner: Vector2i) -> PlacedBuilding:
	if not session.state.can_place(type, corner) or not _entrance_reachable(session, corner + type.entrance_offset):
		return null
	var building := session.state.add_building(type, corner)
	for other in session.state.buildings:
		if not other.type.is_pile and not _entrance_reachable(session, other.entrance_cell()):
			session.state.remove_building(building)
			return null
	_placed.append(building)
	return building


func _entrance_reachable(session: GameSession, entrance: Vector2i) -> bool:
	if not session.pathfinding.is_walkable(entrance):
		return false
	return not session.pathfinding.find_path(_pile_door, entrance).is_empty()


func _nearest_to_middle(map: MapData, tile: MapData.Tile) -> Vector2i:
	return _nearest_tile(map, tile, Vector2i(int(map.width / 2.0), int(map.height / 2.0)))


func _nearest_tile(map: MapData, tile: MapData.Tile, from: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_distance := 1 << 30
	for y in map.height:
		for x in map.width:
			if map.get_tile(x, y) != tile:
				continue
			var distance := absi(x - from.x) + absi(y - from.y)
			if distance < best_distance:
				best_distance = distance
				best = Vector2i(x, y)
	return best


## Runs `seconds` of game time at 1x through the same loop Main uses.
func _run(session: GameSession, seconds: float) -> void:
	var start_time := _game_time
	var clock := session.state.clock
	clock.set_speed(1)
	while _game_time - start_time < seconds:
		var game_delta := clock.advance(REAL_DT)
		for step in clock.sim_steps(game_delta):
			session.worker_system.tick(step)
			session.worker_system.move_workers(step)
			session.path_wear.tick(step)
			session.hunger_system.tick(session.worker_system.workers, step)
			_game_time += step
			_observe(session, step)


func _observe(session: GameSession, step: float) -> void:
	var food_in_storage := _food_in_storage(session)
	var index := 0
	for worker in session.worker_system.workers:
		index += 1
		_min_hunger = minf(_min_hunger, worker.hunger)
		var entry: Dictionary = _track.get(index, {"sig": "", "since": _game_time, "hungry_since": -1.0, "reported": false, "hreported": false, "eating": false})
		var is_eating := worker.state == Worker.State.EATING
		if is_eating and not entry["eating"]:
			_eating_starts += 1
		entry["eating"] = is_eating
		_check_stuck(worker, entry, index)
		_check_hunger(worker, entry, food_in_storage, index)
		_track[index] = entry


func _check_stuck(worker: Worker, entry: Dictionary, index: int) -> void:
	if worker.environment_multiplier <= 0.0:   # asleep or flooded out: not stuck
		entry["since"] = _game_time
		return
	var waiting := worker.state == Worker.State.IDLE or worker.state == Worker.State.AT_WORKPLACE
	var signature := "%d|%s|%.2f|%d|%s" % [worker.state, str(worker.tile), worker.chop_progress, worker.carried_amount, worker.task.get_class() if worker.task != null else ""]
	if waiting or signature != entry["sig"]:
		entry["sig"] = signature
		entry["since"] = _game_time
		entry["reported"] = false
		return
	if _game_time - float(entry["since"]) > STUCK_LIMIT and not entry["reported"]:
		entry["reported"] = true
		_stuck_reports.append("worker %d (%s) in state %d at %s since %.0f s, now %.0f s" % [index, worker.display_name, worker.state, str(worker.tile), entry["since"], _game_time])


func _check_hunger(worker: Worker, entry: Dictionary, food_in_storage: bool, index: int) -> void:
	var hungry := worker.hunger < _hunger_def.eat_below
	if not (hungry and food_in_storage):
		entry["hungry_since"] = -1.0
		entry["hreported"] = false
		return
	if float(entry["hungry_since"]) < 0.0:
		entry["hungry_since"] = _game_time
	elif _game_time - float(entry["hungry_since"]) > HUNGRY_LIMIT and not entry["hreported"]:
		entry["hreported"] = true
		_hungry_reports.append("worker %d (%s) hunger %.1f at %.0f s, state %d" % [index, worker.display_name, worker.hunger, _game_time, worker.state])


func _food_in_storage(session: GameSession) -> bool:
	for resource in _ctx.resource_catalog.resources:
		if resource.food_value > 0.0 and session.state.stockpile.total(resource) > 0:
			return true
	return false


func _snapshot(session: GameSession) -> Dictionary:
	return {
		"buildings": session.state.buildings.size(),
		"workers": session.worker_system.workers.size(),
		"wood": session.state.stockpile.total(_wood),
		"berries": session.state.stockpile.total(_berries),
		"hours": snappedf(session.state.clock.total_hours, 0.001),
	}


func _report_phase(label: String, session: GameSession) -> void:
	print("  %s: %s, %s, stuck %d, hungry %d" % [label, session.state.clock.describe(), str(_snapshot(session)), _stuck_reports.size(), _hungry_reports.size()])


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
