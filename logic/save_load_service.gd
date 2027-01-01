class_name SaveLoadService
extends RefCounted
## Quick save file. JSON at user://saves/quicksave.json, with "version".

const DIFFICULTIES: DifficultyCatalog = preload("res://data/difficulty_catalog.tres")
const SAVE_VERSION: int = 4
## The oldest save version the game still loads.
const MIN_SAVE_VERSION: int = 1
const QUICKSAVE_PATH: String = "user://saves/quicksave.json"

## Why the last load_game / from_dictionary returned null ("" after a good load).
static var last_error: String = ""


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
	# Write a temp file first, so a crash mid-write never destroys the old save.
	var tmp := path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(text)
	file.close()
	if not written:
		DirAccess.remove_absolute(tmp)
		return false
	return DirAccess.rename_absolute(tmp, path) == OK


static func has_save(path: String = QUICKSAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


## Builds a fresh session (logic only, no nodes). Order: settings -> map -> GameState (rules, clock)
## -> buildings -> PathfindingService -> WorkerSystem -> hunger def ->
## roads -> workers -> link pile owners -> PathWearSystem -> wear -> growth -> fields -> HungerSystem.
## Saves older than version 3 have no "fields" and load with none.
## Returns null on a missing/bad/unsupported-version file; `last_error` then says why.
static func load_game(ctx: SaveContext, path: String = QUICKSAVE_PATH) -> GameSession:
	last_error = ""
	if not FileAccess.file_exists(path):
		last_error = "No save file found."
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "The save file could not be opened."
		return null
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		last_error = "This save file is damaged."
		return null
	var session := from_dictionary(parsed, ctx)
	if session != null:
		session.source_text = text
	return session


## Plain-data round trip, used by tests (no file).
static func to_dictionary(session: GameSession, _ctx: SaveContext, display_name: String = "") -> Dictionary:
	var growth: TileGrowthService = session.worker_system.workplaces.growth
	session.worker_system.ties.settle()
	var result := {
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
		"fields": SaveFieldSerializer.write(session.state),
		"orchards": SaveFieldSerializer.write_ages(session.state),
		"soil": SaveFieldSerializer.write_soil(session.state),
		"stumps": session.state.fields.export_stumps(),
		"letters": SaveLetterSerializer.write(session.state.letters),
		"stranger": SaveStrangerSerializer.write(session.state),
		"effects": session.state.effects.export_list(),
		"road_word": session.state.road_word.to_dictionary(),
		"speaker": session.state.speaker.to_dictionary(),
		"quarrel": session.state.quarrel.to_dictionary(),
		"production_limits": _write_limits(session.state.orders),
		"next_settler_id": session.worker_system.next_settler_id,
		"bonds": session.social.to_array() if session.social != null else [],
		"stories": SaveStoriesSerializer.write(session.stories, session.state),
		"feast": {"last_year": session.state.last_feast_year},
		"ties": session.state.ties.to_dictionary(),
		"fire": {"last_day": session.state.last_fire_day, "burnt": _write_burnt(session.state)},
		"chronicle": SaveChronicleSerializer.write(session.state.chronicle),
		"free_time": session.state.free_time.to_dictionary(),
		"visitors": session.state.visitors.to_dictionary(),
		"bandits": session.state.bandits.to_dictionary(),
		"saga": _write_saga(session.state),
		"region": session.state.region.to_dictionary(),
		"nature": session.state.nature.to_dictionary(),
		"messages": SaveMessageSerializer.write(session.state.messages),
		"pause_goal": session.state.pause_goal.to_dictionary(),
		"village_orders": session.state.village_orders.to_dictionary(),
		"research": session.state.research.write(),
		"rank": session.state.ranks.write(),
		"grove": session.state.grove.to_dictionary(),
		"camera_spots": session.state.camera_spots.to_dictionary(),
		"squads": session.state.squads.to_dictionary(),
		"enemies": _write_enemies(session.worker_system.combat),
		"raids": session.worker_system.raids.to_dictionary(),
		"life": session.state.life.to_dictionary(),
		"legacy": session.state.legacy.to_dictionary(),
		"departed": session.worker_system.family.departed_to_array(),
		"food_order": session.state.food_order.to_array(),
		"mix_foods": session.state.food_order.mix,
		"day_tally": session.state.ledger.to_dictionary(),
		"history": session.state.season_log.to_dictionary(),
		"played": roundi(session.state.played_seconds),
		"difficulty": String(session.state.difficulty.id),
		"village": session.state.identity.to_dictionary(),
		"treasury": session.state.treasury.to_dictionary(),
		"market": session.state.market.to_dictionary(),
		"reserve": session.state.reserves.to_dictionary(),
		"hidden_needs": session.state.dismissed_needs.duplicate(),
	}
	if not session.picture.is_empty():
		result["meta"]["picture"] = session.picture
	return result


static func _write_saga(state: GameState) -> Dictionary:
	var result := state.saga.to_dictionary()
	if state.saga.captive != null:
		result["captive"] = SaveWorkerSerializer._write_worker(state.saga.captive, state)
	return result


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
	state.letters.catalog = ctx.letter_catalog
	SaveLetterSerializer.apply(data.get("letters", {}), state.letters)
	state.effects.import_list(data.get("effects", []))
	# Older saves have none of the three.
	state.road_word.read(data.get("road_word", {}))
	state.speaker.read(data.get("speaker", {}), state.clock.year())
	state.quarrel.read(data.get("quarrel", {}))
	state.last_feast_year = int(data.get("feast", {}).get("last_year", 0))
	state.last_fire_day = int(data.get("fire", {}).get("last_day", 0))
	state.research.catalog = ctx.research_catalog
	state.research.read(data.get("research", {}))
	state.ranks.catalog = ctx.rank_catalog
	SaveWorldSerializer.apply_world(data["world"], state, session.settings)
	state.grove.read(data.get("grove", {}))
	state.camera_spots.read(data.get("camera_spots", {}))
	state.squads.read(data.get("squads", {}))   # older saves have none
	var buildings: Array[PlacedBuilding] = SaveBuildingSerializer.apply(data["buildings"], state, ctx)
	_read_burnt(data.get("fire", {}).get("burnt", []), state, ctx)
	_read_limits(data.get("production_limits", {}), state.orders, ctx)
	state.village_orders.read(data.get("village_orders", {}))   # older saves have none
	session.pathfinding = PathfindingService.new(state, ctx.terrain_catalog)
	var system: WorkerSystem = WorkerSystem.new(state, session.pathfinding)
	system.set_hunger_def(ctx.hunger_def)
	system.set_routine_def(ctx.daily_routine_def)
	session.worker_system = system
	SaveWorldSerializer.apply_roads(data["world"], state, ctx)
	var workers: Array[Worker] = SaveWorkerSerializer.apply_workers(data["workers"], system, state, buildings, ctx)
	SaveBuildingSerializer.link_owners(data["buildings"], buildings, workers)
	SaveStrangerSerializer.apply(data.get("stranger", {}), system, state, buildings, ctx)
	system.next_settler_id = maxi(system.next_settler_id, int(data.get("next_settler_id", 1)))
	system.family.load_departed(data.get("departed", []))
	system.family.reserve_names(system.names)
	session.path_wear = PathWearSystem.new(state, session.pathfinding, ctx.path_wear_def)
	system.wear = session.path_wear
	SaveWorldSerializer.apply_wear(data["world"], session.path_wear)
	SaveWorldSerializer.apply_growth(data["world"], system.workplaces.growth)
	SaveFieldSerializer.apply_soil(data.get("soil", []), state)
	SaveFieldSerializer.apply(data.get("fields", []), data.get("orchards", []), state, ctx)
	state.fields.import_stumps(data.get("stumps", []))
	SaveChronicleSerializer.apply(data.get("chronicle", {}), state.chronicle)
	SaveMessageSerializer.apply(data.get("messages", []), state.messages)
	state.pause_goal.read(data.get("pause_goal", {}), ctx.find_resource)   # older saves have none
	state.life.read(data.get("life", {}))
	state.life.find_wisher_ids(system.workers)
	state.legacy.read(data.get("legacy", {}))   # older saves have none
	state.food_order.read(data.get("food_order", []))
	state.food_order.set_mix(bool(data.get("mix_foods", true)))
	state.ledger.read(data.get("day_tally", {}))
	# Older saves have neither: no silver, default keep amounts.
	state.treasury.read(data.get("treasury", {}))
	state.market.read(data.get("market", {}), ctx.find_resource)
	state.reserves.read(data.get("reserve", {}), ctx.find_resource)   # older saves have none
	var hidden_needs: Dictionary = data.get("hidden_needs", {})   # older saves have none
	for key: String in hidden_needs:
		state.dismissed_needs[key] = float(hidden_needs[key])
	state.season_log.read(data.get("history", {}))   # older saves have none
	state.played_seconds = float(data.get("played", 0.0))   # older saves have none
	state.identity = VillageIdentity.from_dictionary(data.get("village"))
	state.difficulty = DIFFICULTIES.find(StringName(str(data.get("difficulty", ""))))
	state.free_time.read(data.get("free_time", {}))   # older saves have none
	state.ties.read(data.get("ties", {}))   # older saves have none
	state.visitors.read(data.get("visitors", {}))   # older saves have none
	state.bandits.read(data.get("bandits", {}))
	var saga: Dictionary = data.get("saga", {})   # older saves have none
	state.saga.read(saga)
	var captive: Dictionary = saga.get("captive", {})
	if not captive.is_empty() and ctx.find_unit(StringName(str(captive.get("unit", "")))) != null:
		state.saga.captive = SaveStoriesSerializer._read_away(captive, ctx.find_unit(&"worker"), system, ctx)
	state.region.read(data.get("region", {}))
	state.nature.read(data.get("nature", {}))   # older saves have none
	_read_enemies(data.get("enemies", []), system.combat)   # older saves have none
	system.raids.restore(data.get("raids", {}))
	system.camps.restore()
	# Delivery orders aren't saved. Last, so a ground pile can't land on a field or sapling.
	for worker in system.workers:
		if worker.carried_amount > 0:
			system.stash_carried(worker)
	session.hunger_system = HungerSystem.new(ctx.hunger_def, state.clock.def.seconds_per_game_hour)
	session.hunger_system.difficulty = state.difficulty.hunger
	if ctx.social_def != null:
		session.social = SocialSystem.new(ctx.social_def, state, system)
		var bonds: Variant = data.get("bonds", [])   # older saves have none
		if bonds is Array:
			session.social.load_array(bonds)
	session.stories = LifeStories.new(state, system, session.social, ctx.find_unit(&"worker"))
	SaveStoriesSerializer.apply(data.get("stories", {}), session.stories, state, buildings, system, ctx)
	session.warmth_system = WarmthSystem.new(ctx.warmth_def, state, system, ctx.resource_catalog)
	session.warmth_system.apply()
	system.happiness.refresh()
	if data.has("rank"):
		state.ranks.read(str(data["rank"]))
	else:
		state.ranks.adopt(system)
	return session


static func _write_enemies(combat: CombatSystem) -> Array:
	return combat.enemies().map(func(enemy: Combatant) -> Dictionary:
		return {"kind": String(enemy.enemy.id), "x": enemy.tile.x, "y": enemy.tile.y,
				"health": enemy.health, "ammo": enemy.ammo, "fleeing": enemy.fleeing, "loaded": enemy.loaded,
				"stock": enemy.after_stock})


static func _read_enemies(raw: Array, combat: CombatSystem) -> void:
	for entry: Dictionary in raw:
		var kind := EnemyDef.find(StringName(str(entry.get("kind", ""))))
		if kind == null:
			continue
		var enemy := combat.add_enemy(kind, Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0))))
		enemy.health = clampi(int(entry.get("health", kind.health)), 1, kind.health)
		enemy.ammo = maxi(int(entry.get("ammo", kind.ammo)), 0)
		enemy.loaded = bool(entry.get("loaded", false))
		enemy.after_stock = bool(entry.get("stock", false))
		if bool(entry.get("fleeing", false)):
			combat.battle.flee_again(enemy)


## Limits as {resource_id: amount}.
static func _write_limits(orders: WorkOrders) -> Dictionary:
	var result := {}
	for resource in orders.limits:
		result[String(resource.id)] = orders.limits[resource]
	return result


## Older saves have none.
static func _read_limits(data: Dictionary, orders: WorkOrders, ctx: SaveContext) -> void:
	for id in data:
		var resource := ctx.find_resource(StringName(str(id)))
		# A limit counts every quality, so it only sits on the plain good.
		if resource != null and resource.base == null:
			orders.set_limit(resource, int(data[id]))


## True if the game can read a save of this version (MIN_SAVE_VERSION..SAVE_VERSION).
static func is_supported_version(version: int) -> bool:
	return version >= MIN_SAVE_VERSION and version <= SAVE_VERSION


## A readable reason why a save of this version can't be loaded ("" if it can).
static func version_error(version: int) -> String:
	if is_supported_version(version):
		return ""
	if version > SAVE_VERSION:
		return "This save was made by a newer version of the game (save version %d, this game reads up to %d)." % [version, SAVE_VERSION]
	return "This save is too old or damaged (save version %d, this game reads %d to %d)." % [version, MIN_SAVE_VERSION, SAVE_VERSION]


static func _is_valid(data: Dictionary) -> bool:
	last_error = version_error(read_version(data))
	if not last_error.is_empty():
		return false
	if not (data.get("world") is Dictionary) or not (data.get("clock") is Dictionary):
		last_error = "This save file is damaged."
		return false
	if not (data.get("buildings") is Array and data.get("workers") is Array):
		last_error = "This save file is damaged."
		return false
	if not SaveValidator.is_well_formed(data):
		last_error = "This save file is damaged."
		return false
	return true


## The version number written in a save (-1 if there is none or it is not a number).
static func read_version(data: Dictionary) -> int:
	var version: Variant = data.get("version", -1)
	if version is int or version is float or version is String:
		return int(version)
	return -1


static func _write_burnt(state: GameState) -> Array:
	return state.burnt.map(func(entry: Dictionary) -> Array:
		return [String(entry["type"].id), entry["position"].x, entry["position"].y, entry["rotation"],
				entry.get("day", 0)])


## Call after the buildings are back: placing one forgets what burnt under it.
static func _read_burnt(raw: Array, state: GameState, ctx: SaveContext) -> void:
	state.burnt.clear()
	for entry: Array in raw:
		var type := ctx.find_building(StringName(str(entry[0]))) if entry.size() >= 4 else null
		if type != null:
			state.burnt.append({"type": type, "position": Vector2i(int(entry[1]), int(entry[2])),
					"rotation": int(entry[3])})
			if entry.size() > 4 and int(entry[4]) > 0:
				state.burnt.back()["day"] = int(entry[4])
