extends SceneTree
## One whole game year through the real systems: seasons, wheat fields, berry bushes and hunger.
## The clock is the real one with seconds_per_game_hour = 2.5, so a year (12 days x 24 h) is
## 720 s of game time. A staffed settlement (storehouse, houses, farmhouse with 2 farmers and
## 12 field tiles, forager hut) runs the whole year; every season change, every field tile state
## change, every berry bush regrowth and the lowest hunger are recorded and checked.
## Run from the project folder (takes a few minutes):
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_year.gd

const SEED := 12345
const SECONDS_PER_GAME_HOUR := 2.5
const REAL_DT := 0.05
const FIELD_RECT_SIZE := Vector2i(4, 3)  ## 12 tiles
const STOCK_BERRIES := 400
const STOCK_FOOD := 300
const WINTER_EMPTIED_BUSHES := 4  ## bushes emptied when winter starts, to watch they stay empty

var _failures: int = 0
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")
var _start: StartSettings = load("res://data/start_settings.tres")
var _hunger_def: HungerDef = _slow_hunger()
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _crop: CropDef = load("res://data/crops/wheat.tres")
var _clock_def: GameClockDef
var _pile_door: Vector2i

var _game_time: float = 0.0
var _season_log: Array[String] = []  ## season ids in the order season_changed sent them
var _season_times: Dictionary = {}  ## id -> game time of its first start
var _tile_history: Dictionary = {}  ## cell -> Array of {state, time, season}
var _prev_state: Dictionary = {}  ## cell -> last CropState seen
var _planted_without_plow: Array[String] = []
var _planted_in: Dictionary = {}  ## season id -> count of GROWING events
var _plowed_in: Dictionary = {}  ## season id -> count of PLOWED events
var _harvested_in: Dictionary = {}  ## season id -> count of harvests
var _farmer_harvests: Dictionary = {}
var _died_in: Dictionary = {}  ## season id -> crops that died
var _first_harvest_time: float = -1.0
var _last_harvest_time: float = -1.0
var _bush_empty: Dictionary = {}  ## cell -> true while it is an empty bush
var _regrow_in: Dictionary = {}  ## season id -> bush regrowth count
var _max_wheat_in_stock: int = 0
var _min_hunger_with_food: float = 1000.0
var _zero_hunger_reports: Array[String] = []
var _food_in_storage: bool = true
var _next_hourly_check: float = 0.0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_clock_def = (load("res://data/game_clock.tres") as GameClockDef).duplicate() as GameClockDef
	_clock_def.seconds_per_game_hour = SECONDS_PER_GAME_HOUR
	_check(_clock_def.season_catalog != null, "(setup) the clock has the real season catalog")
	var session := _make_session()
	var farmhouse := _script_settlement(session)
	if farmhouse == null:
		_finish()
		return
	_watch(session)
	var clock := session.state.clock
	var start_hours := clock.total_hours
	var year_hours := float(clock.def.hours_per_day * clock.def.season_catalog.days_per_year())
	_check(clock.season() != null and clock.season().id == &"spring", "(setup) the game starts in spring")
	_season_log.append(String(clock.season().id))
	_season_times[String(clock.season().id)] = 0.0
	print("  start: %d workers, %d field tiles, %s" % [session.worker_system.workers.size(), session.state.fields.cells_of(farmhouse).size(), clock.describe_with_season()])

	clock.set_speed(1)
	while clock.total_hours - start_hours < year_hours:
		var game_delta := clock.advance(REAL_DT)
		for step in clock.sim_steps(game_delta):
			session.worker_system.tick(step)
			session.worker_system.move_workers(step)
			session.path_wear.tick(step)
			session.hunger_system.tick(session.worker_system.workers, step)
			_game_time += step
			_observe(session)
	_report(session, farmhouse)
	_check_results(session)
	_finish()


func _finish() -> void:
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


# --- setup ---------------------------------------------------------------

func _make_session() -> GameSession:
	var session := GameSession.new()
	var settings := (load("res://data/default_map_settings.tres") as MapSettings).duplicate() as MapSettings
	settings.map_seed = SEED
	session.settings = settings
	session.state = GameState.new(MapGenerator.generate(settings))
	session.state.rules = load("res://data/game_rules.tres")
	session.state.clock = GameClock.new(_clock_def)
	session.pathfinding = PathfindingService.new(session.state, _terrain)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.worker_system.set_hunger_def(_hunger_def)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, load("res://data/path_wear.tres"))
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


## Storehouse with food, three houses, forager hut, farmhouse with 2 farmers and 12 field tiles.
## Returns the farmhouse (null if the setup failed).
func _script_settlement(session: GameSession) -> PlacedBuilding:
	var state := session.state
	var anchor := _nearest_tile(state.map, MapData.Tile.BERRY_BUSH, Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0)))
	_check(anchor != Vector2i(-1, -1), "(setup) the seed has bushes")
	var storehouse := _place(session, "storehouse", anchor + Vector2i(4, 4))
	var forager_hut := _place(session, "forager_hut", anchor)
	_place(session, "house", anchor + Vector2i(-5, 3))
	_place(session, "house", anchor + Vector2i(-5, 6))
	_place(session, "house", anchor + Vector2i(-5, 9))
	var farmhouse := _place(session, "farmhouse", anchor + Vector2i(8, 0))
	if storehouse == null or farmhouse == null or forager_hut == null:
		return null
	var goods: Dictionary[ResourceDef, int] = {_berries: STOCK_BERRIES, _food: STOCK_FOOD}
	state.stockpile.add(goods)
	_check(state.stockpile.total(_berries) > 0 and state.stockpile.total(_food) > 0, "(setup) food is stored: berries %d, food %d (the storehouse holds at most 100 of each)" % [state.stockpile.total(_berries), state.stockpile.total(_food)])
	var field_rect := _find_field_rect(session, farmhouse)
	_check(field_rect.size != Vector2i.ZERO, "(setup) found a free 4x3 field spot")
	if field_rect.size == Vector2i.ZERO:
		return null
	var command := PlaceFieldCommand.new(farmhouse, field_rect)
	_check(state.execute(command), "(setup) PlaceFieldCommand accepted")
	_check(state.fields.cells_of(farmhouse).size() == FIELD_RECT_SIZE.x * FIELD_RECT_SIZE.y, "(setup) 12 field tiles (%d)" % state.fields.cells_of(farmhouse).size())
	_check(session.worker_system.workers.size() >= 4, "(setup) at least 4 workers (%d)" % session.worker_system.workers.size())
	var pool: Array[Worker] = []
	pool.assign(session.worker_system.workers)
	for i in 2:
		if not pool.is_empty():
			_check(state.execute(AssignWorkerCommand.new(pool.pop_back(), farmhouse)), "(setup) farmer %d assigned" % (i + 1))
	if not pool.is_empty():
		state.execute(AssignWorkerCommand.new(pool.pop_back(), forager_hut))
	return farmhouse


func _find_field_rect(session: GameSession, farmhouse: PlacedBuilding) -> Rect2i:
	var origin := farmhouse.grid_position
	for radius in range(1, 8):
		for dy in range(-radius - 3, radius + 4):
			for dx in range(-radius - 3, radius + 4):
				var rect := Rect2i(origin + Vector2i(dx, dy), FIELD_RECT_SIZE)
				if session.state.fields.is_rect_in_reach(farmhouse, rect) and session.state.fields.cells_to_add(farmhouse, rect).size() == FIELD_RECT_SIZE.x * FIELD_RECT_SIZE.y:
					return rect
	return Rect2i()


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


func _try_place(session: GameSession, type: BuildingDef, corner: Vector2i) -> PlacedBuilding:
	if not session.state.can_place(type, corner) or not _entrance_reachable(session, corner + type.entrance_offset):
		return null
	var building := session.state.add_building(type, corner)
	for other in session.state.buildings:
		if not other.type.is_pile and not _entrance_reachable(session, other.entrance_cell()):
			session.state.remove_building(building)
			return null
	return building


func _entrance_reachable(session: GameSession, entrance: Vector2i) -> bool:
	if not session.pathfinding.is_walkable(entrance):
		return false
	return not session.pathfinding.find_path(_pile_door, entrance).is_empty()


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


# --- recording -----------------------------------------------------------

func _watch(session: GameSession) -> void:
	var state := session.state
	for cell in _all_field_cells(state):
		_prev_state[cell] = state.fields.crop_state(cell)
	state.clock.season_changed.connect(_on_season_changed.bind(session))
	state.fields.crop_changed.connect(_on_crop_changed.bind(state))
	state.fields.crop_harvested.connect(_on_crop_harvested.bind(state))
	state.tile_changed.connect(_on_tile_changed.bind(state))


func _all_field_cells(state: GameState) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for building in state.buildings:
		cells.append_array(state.fields.cells_of(building))
	return cells


func _season_id(state: GameState) -> String:
	var season := state.clock.season()
	return String(season.id) if season != null else ""


func _on_season_changed(season: SeasonDef, session: GameSession) -> void:
	var id := String(season.id)
	_season_log.append(id)
	if not _season_times.has(id):
		_season_times[id] = _game_time
	print("  season -> %s at %.0f s (%s)" % [id, _game_time, session.state.clock.describe_with_season()])
	if id == "winter":
		_empty_some_bushes(session.state)


## Empties a few bushes at the start of winter, so we can see that they do not regrow in it.
func _empty_some_bushes(state: GameState) -> void:
	var emptied := 0
	for y in state.map.height:
		for x in state.map.width:
			if emptied < WINTER_EMPTIED_BUSHES and state.map.get_tile(x, y) == MapData.Tile.BERRY_BUSH:
				state.set_tile(Vector2i(x, y), MapData.Tile.BERRY_BUSH_EMPTY)
				emptied += 1


func _on_crop_changed(cell: Vector2i, state: GameState) -> void:
	var crop_state := state.fields.crop_state(cell)
	var old: int = _prev_state.get(cell, FieldService.CropState.UNPLOWED)
	var season := _season_id(state)
	if not _tile_history.has(cell):
		_tile_history[cell] = []
	if crop_state == old and state.fields.is_field(cell):
		return
	_tile_history[cell].append({"state": crop_state, "time": _game_time, "season": season})
	_prev_state[cell] = crop_state
	match crop_state:
		FieldService.CropState.PLOWED:
			_plowed_in[season] = int(_plowed_in.get(season, 0)) + 1
		FieldService.CropState.GROWING:
			_planted_in[season] = int(_planted_in.get(season, 0)) + 1
			if old != FieldService.CropState.PLOWED:
				_planted_without_plow.append("%s planted at %.0f s from state %d" % [str(cell), _game_time, old])
		FieldService.CropState.UNPLOWED:
			_note_unplowed(old, season)


func _on_crop_harvested(_cell: Vector2i, _crop_def: CropDef, _farmer: Worker, state: GameState) -> void:
	var season := _season_id(state)
	_farmer_harvests[season] = int(_farmer_harvests.get(season, 0)) + 1


func _note_unplowed(old: int, season: String) -> void:
	if old == FieldService.CropState.RIPE and not _is_death_season(season):
		_harvested_in[season] = int(_harvested_in.get(season, 0)) + 1
		if _first_harvest_time < 0.0:
			_first_harvest_time = _game_time
		_last_harvest_time = _game_time
	elif old == FieldService.CropState.GROWING or old == FieldService.CropState.RIPE:
		_died_in[season] = int(_died_in.get(season, 0)) + 1


func _is_death_season(season: String) -> bool:
	for dying in _crop.dies_in:
		if String(dying.id) == season:
			return true
	return false


func _on_tile_changed(cell: Vector2i, state: GameState) -> void:
	var tile := state.map.get_tile(cell.x, cell.y)
	if tile == MapData.Tile.BERRY_BUSH_EMPTY:
		_bush_empty[cell] = true
	elif tile == MapData.Tile.BERRY_BUSH and _bush_empty.has(cell):
		_bush_empty.erase(cell)
		var season := _season_id(state)
		_regrow_in[season] = int(_regrow_in.get(season, 0)) + 1


func _observe(session: GameSession) -> void:
	if _game_time >= _next_hourly_check:
		_next_hourly_check = _game_time + SECONDS_PER_GAME_HOUR
		_food_in_storage = _any_food_in_storage(session)
		_max_wheat_in_stock = maxi(_max_wheat_in_stock, session.state.stockpile.total(_wheat))
	if not _food_in_storage:
		return
	var index := 0
	for worker in session.worker_system.workers:
		index += 1
		_min_hunger_with_food = minf(_min_hunger_with_food, worker.hunger)
		if worker.hunger <= 0.0 and _zero_hunger_reports.size() < 10:
			_zero_hunger_reports.append("worker %d (%s) at %.0f s, state %d" % [index, worker.display_name, _game_time, worker.state])


func _any_food_in_storage(session: GameSession) -> bool:
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	for resource in catalog.resources:
		if resource.food_value > 0.0 and session.state.stockpile.total(resource) > 0:
			return true
	return false


# --- report and checks -----------------------------------------------------

func _report(session: GameSession, farmhouse: PlacedBuilding) -> void:
	print("  end: %s, wheat in stock now %d (max %d), min hunger while food stored %.2f" % [session.state.clock.describe_with_season(), session.state.stockpile.total(_wheat), _max_wheat_in_stock, _min_hunger_with_food])
	print("  seasons in order: %s" % str(_season_log))
	print("  season start times (s): %s" % str(_season_times))
	print("  plowed per season: %s, planted: %s, harvested: %s, died: %s" % [str(_plowed_in), str(_planted_in), str(_harvested_in), str(_died_in)])
	print("  first harvest %.0f s, last harvest %.0f s; bush regrowths per season: %s" % [_first_harvest_time, _last_harvest_time, str(_regrow_in)])
	for cell in session.state.fields.cells_of(farmhouse):
		var line := PackedStringArray()
		for entry in _tile_history.get(cell, []):
			line.append("%s@%.0f(%s)" % [_state_name(entry["state"]), entry["time"], str(entry["season"]).substr(0, 2)])
		print("    tile %s: %s" % [str(cell), " ".join(line)])


func _state_name(crop_state: int) -> String:
	return ["UNPLOWED", "PLOWED", "GROWING", "RIPE"][crop_state]


func _check_results(session: GameSession) -> void:
	_check(_season_log == ["spring", "summer", "autumn", "winter", "spring"], "seasons go spring, summer, autumn, winter, spring %s" % str(_season_log))
	_check(session.state.clock.year() == 2, "the year ends in year 2 (%d)" % session.state.clock.year())
	_check(_planted_without_plow.is_empty(), "every tile was PLOWED before GROWING %s" % str(_planted_without_plow))
	_check(int(_planted_in.get("spring", 0)) > 0, "wheat was planted in spring (%d)" % int(_planted_in.get("spring", 0)))
	_check(int(_planted_in.get("autumn", 0)) == 0 and int(_planted_in.get("winter", 0)) == 0, "no planting in autumn or winter (%s)" % str(_planted_in))
	_check(_first_harvest_time >= 0.0, "wheat was harvested")
	var winter_start: float = _season_times.get("winter", INF)
	_check(_first_harvest_time >= 0.0 and _first_harvest_time < winter_start, "wheat harvested before winter starts (%.0f s < %.0f s)" % [_first_harvest_time, winter_start])
	_check(int(_farmer_harvests.get("winter", 0)) == 0, "nothing harvested in winter")
	_check(not _farmer_harvests.is_empty(), "(setup) harvests are counted")
	_check(_max_wheat_in_stock > 0, "wheat reaches the storehouse (max %d)" % _max_wheat_in_stock)
	_check(int(_plowed_in.get("autumn", 0)) > 0, "some tiles were plowed in autumn (%d)" % int(_plowed_in.get("autumn", 0)))
	_check(int(_regrow_in.get("winter", 0)) == 0, "no berry bush regrows in winter (%d)" % int(_regrow_in.get("winter", 0)))
	_check(_zero_hunger_reports.is_empty(), "nobody's hunger reaches 0 while food is stored %s" % str(_zero_hunger_reports))


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1


## The real hunger data, but hunger falls per game hour at the same speed per REAL second as in
## the real game. The seasons are compressed here (2.5 s per game hour instead of 10), but tasks
## still take real seconds, so without this workers would starve 4 times too fast.
static func _slow_hunger() -> HungerDef:
	var def := (load("res://data/hunger.tres") as HungerDef).duplicate() as HungerDef
	def.loss_per_game_hour = def.loss_per_game_hour * SECONDS_PER_GAME_HOUR / 10.0
	return def
