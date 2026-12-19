class_name SaveLoadService
extends RefCounted
## Quick save file. JSON at user://saves/quicksave.json, with "version".

const SAVE_VERSION: int = 1
const QUICKSAVE_PATH: String = "user://saves/quicksave.json"


## Saves into a named slot (user://saves/<slot>.json). `display_name` is what the list shows.
static func save_slot(session: GameSession, ctx: SaveContext, slot_name: String, display_name: String = "") -> bool:
	var path := SaveSlots.slot_path(slot_name)
	if path.is_empty():
		return false
	var shown := display_name.strip_edges() if not display_name.strip_edges().is_empty() else slot_name
	return save_game(session, ctx, path, shown)


static func load_slot(ctx: SaveContext, slot_name: String) -> GameSession:
	var path := SaveSlots.slot_path(slot_name)
	if path.is_empty():
		return null
	return load_game(ctx, path)


static func save_game(session: GameSession, ctx: SaveContext, path: String = QUICKSAVE_PATH, display_name: String = "") -> bool:
	var text: String = JSON.stringify(to_dictionary(session, ctx, display_name))
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true


static func has_save(path: String = QUICKSAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


## Builds a fresh session (logic only, no nodes). Order: settings -> map -> GameState (rules, clock)
## -> buildings -> PathfindingService -> WorkerSystem (spawn_existing = false) -> hunger def ->
## roads -> workers -> link pile owners -> PathWearSystem -> wear -> growth -> HungerSystem.
## Returns null on a missing/bad/wrong-version file.
static func load_game(ctx: SaveContext, path: String = QUICKSAVE_PATH) -> GameSession:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return null
	return from_dictionary(parsed, ctx)


## Plain-data round trip, used by tests (no file).
static func to_dictionary(session: GameSession, _ctx: SaveContext, display_name: String = "") -> Dictionary:
	var growth: TileGrowthService = session.worker_system.workplaces.growth
	return {
		"version": SAVE_VERSION,
		# Only for the save list (not needed to load): the name, the game time and the real time.
		"meta": {
			"name": display_name,
			"when": session.state.clock.describe(),
			"saved_at": int(Time.get_unix_time_from_system()),
		},
		"world": SaveWorldSerializer.write(session.state, session.settings, session.path_wear, growth),
		"buildings": SaveBuildingSerializer.write(session.state, session.worker_system),
		"clock": SaveWorkerSerializer.write_clock(session.state.clock),
		"workers": SaveWorkerSerializer.write_workers(session.worker_system, session.state),
	}


static func from_dictionary(data: Dictionary, ctx: SaveContext) -> GameSession:
	if not _is_valid(data):
		return null
	var session: GameSession = GameSession.new()
	session.settings = SaveWorldSerializer.read_settings(data["world"])
	if session.settings == null:
		return null
	var map: MapData = SaveWorldSerializer.read_map(data["world"], session.settings)
	if map == null:
		return null
	var state: GameState = GameState.new(map)
	state.rules = ctx.game_rules
	state.clock = GameClock.new(ctx.clock_def)
	SaveWorkerSerializer.apply_clock(data["clock"], state.clock)
	session.state = state
	var buildings: Array[PlacedBuilding] = SaveBuildingSerializer.apply(data["buildings"], state, ctx)
	session.pathfinding = PathfindingService.new(state, ctx.terrain_catalog)
	var system: WorkerSystem = WorkerSystem.new(state, session.pathfinding, false)
	system.set_hunger_def(ctx.hunger_def)
	session.worker_system = system
	SaveWorldSerializer.apply_roads(data["world"], state, ctx)
	var workers: Array[Worker] = SaveWorkerSerializer.apply_workers(data["workers"], system, state, buildings, ctx)
	SaveBuildingSerializer.link_owners(data["buildings"], buildings, workers)
	session.path_wear = PathWearSystem.new(state, session.pathfinding, ctx.path_wear_def)
	system.wear = session.path_wear
	SaveWorldSerializer.apply_wear(data["world"], session.path_wear)
	SaveWorldSerializer.apply_growth(data["world"], system.workplaces.growth)
	session.hunger_system = HungerSystem.new(ctx.hunger_def, state.clock.def.seconds_per_game_hour)
	return session


static func _is_valid(data: Dictionary) -> bool:
	if int(data.get("version", -1)) != SAVE_VERSION:
		return false
	if not (data.get("world") is Dictionary) or not (data.get("clock") is Dictionary):
		return false
	return data.get("buildings") is Array and data.get("workers") is Array
