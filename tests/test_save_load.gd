extends SceneTree
## Save and load: a hand-built session (storehouse with goods, houses with workers, a woodcutter
## with a worker and a custom work area, a construction site with materials and progress, piles,
## roads, worn tiles, a stump, a sapling with a half-run timer, hunger, clock on day 3) is saved to
## a dictionary, to a file and through JSON text, loaded again and compared. Also: workers load
## idle, no duplicate house workers, wrong version and garbage files give null.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_save_load.gd

const TEST_PATH := "user://saves/test_save.json"

var _failures: int = 0
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _log_pile: BuildingDef = load("res://data/buildings/log_pile.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _field_cells: Array[Vector2i] = []

const SAPLING_CELL := Vector2i(5, 8)
const STUMP_CELL := Vector2i(5, 10)
const WORN_A := Vector2i(6, 5)
const WORN_B := Vector2i(7, 5)


func _initialize() -> void:
	var ctx := _make_context()
	var session := _make_session(ctx)
	_test_dictionary_round_trip(session, ctx)
	_test_file_round_trip(session, ctx)
	_test_json_text_round_trip(session, ctx)
	_test_loaded_workers_idle(session, ctx)
	_test_bad_files(session, ctx)
	_test_version_1_save(session, ctx)
	_test_version_2_names(session, ctx)
	_test_non_default_name_kept(ctx)
	_test_too_new_save(session, ctx)
	_test_loaded_game_keeps_running(session, ctx)
	_test_fields(session, ctx)
	_test_version_2_without_fields(session, ctx)
	_test_unknown_building_keeps_indexes(session, ctx)
	_test_generator_version(session, ctx)
	_test_save_leaves_no_tmp_file(session, ctx)
	_test_bonds(session, ctx)
	_test_clothes(session, ctx)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_bonds(session: GameSession, ctx: SaveContext) -> void:
	session.social = SocialSystem.new(ctx.social_def, session.state, session.worker_system)
	var workers := session.worker_system.workers
	session.social.add_affinity(workers[0], workers[1], 12.0)
	var data := SaveLoadService.to_dictionary(session, ctx)
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	var restored := loaded.worker_system.workers
	_check(loaded.social.are_friends(restored[0], restored[1]), "friendships survive save and load")
	data.erase("bonds")
	var older := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(older.social.to_array().is_empty(), "a save without bonds loads with none")
	session.social = null


func _test_clothes(session: GameSession, ctx: SaveContext) -> void:
	session.worker_system.workers[0].clothes_left = 5
	var data := SaveLoadService.to_dictionary(session, ctx)
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(loaded.worker_system.workers[0].clothes_left == 5, "warm clothes survive save and load")
	for entry: Dictionary in data["workers"]:
		entry.erase("clothes_left")
	var older := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(older.worker_system.workers[0].clothes_left == 0, "an older save loads in plain clothes")
	session.worker_system.workers[0].clothes_left = 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)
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
	ctx.social_def = load("res://data/social.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	return ctx


# ---------- building the session ----------

func _make_session(ctx: SaveContext) -> GameSession:
	var settings: MapSettings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	settings.map_seed = 4242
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
	_fill_session(session, ctx)
	return session


func _spot(state: GameState, type: BuildingDef, near: Vector2i) -> Vector2i:
	var spot: Variant = state.find_building_spot(type, near)
	_check(spot != null, "found a spot for " + str(type.id))
	return spot if spot != null else near


func _fill_session(session: GameSession, ctx: SaveContext) -> void:
	var state := session.state
	var system := session.worker_system
	var store := state.add_building(_storehouse, _spot(state, _storehouse, Vector2i(18, 18)))
	store.storage.deposit(_wood, 60)
	store.storage.deposit(_stone, 25)
	store.storage.deposit(_berries, 7)
	var worker_unit: UnitDef = load("res://data/units/worker.tres")
	for house_cell in [Vector2i(22, 18), Vector2i(22, 24)]:
		var house := state.add_building(_house, _spot(state, _house, house_cell), 90 if house_cell.y == 18 else 0)
		system.spawn_worker(worker_unit, house)   # a resident, so homes are saved and restored
	var cutter := state.add_building(_woodcutter, _spot(state, _woodcutter, Vector2i(14, 24)), 180)
	var site := state.add_construction_site(_storehouse, _spot(state, _storehouse, Vector2i(26, 28)), 270)
	site.storage.deposit(_wood, 5)
	site.construction.progress = 2.5
	state.add_pile(ctx.game_rules.pile_type, _spot(state, ctx.game_rules.pile_type, Vector2i(12, 12)), 90, {_wood: 9, _stone: 4})
	_make_workers(session, cutter)
	for cell in [Vector2i(10, 30), Vector2i(11, 30), Vector2i(12, 30)]:
		state.add_road(_road, cell)
	_make_fields(state, ctx)
	state.set_tile(STUMP_CELL, MapData.Tile.STUMP)
	state.set_tile(SAPLING_CELL, MapData.Tile.SAPLING)
	system.workplaces.growth.tick(40.0)
	for i in 20:
		session.path_wear.record_step(WORN_A)
	for i in 45:
		session.path_wear.record_step(WORN_B)
	state.clock.total_hours = 2.0 * 24.0 + 9.5
	state.clock.set_speed(3)
	state.clock.set_paused(true)


## A farmhouse with four field tiles: unplowed, plowed, growing (partly) and ripe.
func _make_fields(state: GameState, ctx: SaveContext) -> void:
	var farm := state.add_building(_farmhouse, _spot(state, _farmhouse, Vector2i(28, 12)), 0)
	var rect := Rect2i(farm.grid_position.x, farm.grid_position.y - 3, 2, 2)
	var cells := state.fields.cells_to_add(farm, rect)
	_check(cells.size() == 4, "setup: four field tiles can be added")
	if cells.size() < 4:
		return
	state.fields.add_cells(farm, cells)
	state.fields.plow(cells[1])
	state.fields.plow(cells[2])
	state.fields.plow(cells[3])
	state.fields.plant(cells[3], _wheat)
	state.fields.tick(_wheat.grow_game_hours * ctx.clock_def.seconds_per_game_hour + 1.0)
	state.fields.plant(cells[2], _wheat)
	state.fields.tick(ctx.clock_def.seconds_per_game_hour * 2.0)
	_field_cells = cells


func _make_workers(session: GameSession, cutter: PlacedBuilding) -> void:
	var state := session.state
	var system := session.worker_system
	var unit: UnitDef = load("res://data/units/worker.tres")
	var extra := system.spawn_worker_at(unit, Vector2i(30, 5))
	var assigned := system.spawn_worker_at(unit, cutter.entrance_cell())
	state.assign_worker(assigned, cutter)
	assigned.skills.xp[&"woodcutting"] = 150.25
	extra.skills.xp[&"building"] = 30.5
	assigned.record_meal(load("res://data/resources/food.tres"))
	assigned.hours_since_meal = 2.5
	extra.gender = Worker.Gender.FEMALE
	state.set_work_area(cutter, Rect2i(cutter.grid_position.x - 3, cutter.grid_position.y - 3, 8, 6))
	state.add_pile(_log_pile, _spot(state, _log_pile, Vector2i(16, 30)), 0, {_wood: 3}, assigned)
	var hunger := 20.0
	for worker in system.workers:
		hunger += 17.5
		worker.hunger = hunger
	_check(system.workers.size() >= 4, "session has house workers and extra workers")


# ---------- comparing ----------

func _storage_text(building: PlacedBuilding, ctx: SaveContext) -> String:
	var storage := building.construction.materials if building.is_under_construction() else building.storage
	var parts: Array[String] = []
	for resource in ctx.resource_catalog.resources:
		parts.append("%s=%d" % [resource.id, storage.get_amount(resource)])
	return ",".join(parts)


func _building_text(building: PlacedBuilding, ctx: SaveContext) -> String:
	var progress := building.construction.progress if building.is_under_construction() else -1.0
	return "%s '%s' @%s r%d site=%s p=%.3f [%s] area=%s/%s" % [building.type.id, building.display_name, building.grid_position,
			building.rotation_degrees, building.is_under_construction(), progress,
			_storage_text(building, ctx), building.has_custom_work_area, building.work_area]


func _worker_text(worker: Worker) -> String:
	var home := str(worker.home.grid_position) if worker.home != null else "none"
	var work := str(worker.workplace.grid_position) if worker.workplace != null else "none"
	var carried := "%s x%d" % [worker.carried_resource.id if worker.carried_resource != null else "-", worker.carried_amount]
	return "%s tile=%s home=%s work=%s carry=%s hunger=%.2f skills=%s %s" % [worker.display_name, worker.tile, home, work, carried, worker.hunger, _skills_text(worker), _profile_text(worker)]


## "female age=21 traits=strong,lazy meal=food 2.50h".
func _profile_text(worker: Worker) -> String:
	var ids: Array[String] = []
	for item in worker.traits:
		ids.append(String(item.id))
	var meal := String(worker.last_meal.id) if worker.last_meal != null else "-"
	return "%s age=%d traits=%s meal=%s %.2fh" % ["female" if worker.is_female() else "male", worker.age, ",".join(ids), meal, worker.hours_since_meal]


## "building:30.50 woodcutting:150.25" (sorted, so the order of the dictionary doesn't matter).
func _skills_text(worker: Worker) -> String:
	var parts: Array[String] = []
	for skill_id in worker.skills.xp:
		parts.append("%s:%.2f" % [skill_id, worker.skills.xp[skill_id]])
	parts.sort()
	return " ".join(parts)


func _worker_texts(system: WorkerSystem) -> Array[String]:
	var texts: Array[String] = []
	for worker in system.workers:
		texts.append(_worker_text(worker))
	texts.sort()
	return texts


func _compare(original: GameSession, loaded: GameSession, ctx: SaveContext, label: String) -> void:
	if loaded == null:
		_check(false, label + ": load returned a session")
		return
	_compare_buildings(original, loaded, ctx, label)
	_compare_map_and_roads(original, loaded, label)
	_compare_stock(original, loaded, ctx, label)
	_compare_workers(original, loaded, label)
	_compare_clock(original, loaded, label)
	_compare_wear_and_growth(original, loaded, label)
	_compare_fields(original, loaded, label)


func _compare_buildings(original: GameSession, loaded: GameSession, ctx: SaveContext, label: String) -> void:
	var a := original.state.buildings
	var b := loaded.state.buildings
	_check(a.size() == b.size(), "%s: building count %d vs %d" % [label, a.size(), b.size()])
	for i in mini(a.size(), b.size()):
		_check(_building_text(a[i], ctx) == _building_text(b[i], ctx),
				"%s: building %d: %s vs %s" % [label, i, _building_text(a[i], ctx), _building_text(b[i], ctx)])
		var owner_a: String = a[i].owner_worker.display_name if a[i].owner_worker != null else ""
		var owner_b: String = b[i].owner_worker.display_name if b[i].owner_worker != null else ""
		_check(owner_a == owner_b, "%s: pile owner of building %d: '%s' vs '%s'" % [label, i, owner_a, owner_b])


func _compare_map_and_roads(original: GameSession, loaded: GameSession, label: String) -> void:
	_check(original.state.map.equals(loaded.state.map), label + ": whole map equals")
	_check(loaded.state.map.get_tile(STUMP_CELL.x, STUMP_CELL.y) == MapData.Tile.STUMP, label + ": stump kept")
	_check(loaded.state.map.get_tile(SAPLING_CELL.x, SAPLING_CELL.y) == MapData.Tile.SAPLING, label + ": sapling kept")
	for cell in [Vector2i(10, 30), Vector2i(11, 30), Vector2i(12, 30), Vector2i(13, 30)]:
		var road_a := original.state.road_at(cell)
		var road_b := loaded.state.road_at(cell)
		_check((road_a == null) == (road_b == null), "%s: road presence at %s" % [label, cell])
		if road_a != null and road_b != null:
			_check(road_a.id == road_b.id, "%s: road type at %s" % [label, cell])


func _compare_stock(original: GameSession, loaded: GameSession, ctx: SaveContext, label: String) -> void:
	for resource in ctx.resource_catalog.resources:
		var a := original.state.stockpile.total(resource)
		var b := loaded.state.stockpile.total(resource)
		_check(a == b, "%s: stock of %s %d vs %d" % [label, resource.id, a, b])


func _compare_workers(original: GameSession, loaded: GameSession, label: String) -> void:
	var a := original.worker_system.workers
	var b := loaded.worker_system.workers
	_check(a.size() == b.size(), "%s: worker count %d vs %d (no duplicate house workers)" % [label, a.size(), b.size()])
	_check(_worker_texts(original.worker_system) == _worker_texts(loaded.worker_system),
			"%s: workers equal\n%s\nvs\n%s" % [label, _worker_texts(original.worker_system), _worker_texts(loaded.worker_system)])


func _compare_clock(original: GameSession, loaded: GameSession, label: String) -> void:
	var a := original.state.clock
	var b := loaded.state.clock
	_check(is_equal_approx(a.total_hours, b.total_hours), "%s: clock hours %f vs %f" % [label, a.total_hours, b.total_hours])
	_check(b.day() == 3, label + ": clock is on day 3")
	_check(a.speed == b.speed, label + ": clock speed")
	_check(a.paused == b.paused, label + ": clock paused")


func _compare_wear_and_growth(original: GameSession, loaded: GameSession, label: String) -> void:
	for cell in [WORN_A, WORN_B, Vector2i(8, 5)]:
		_check(is_equal_approx(original.path_wear.count_at(cell), loaded.path_wear.count_at(cell)), "%s: wear count at %s" % [label, cell])
		_check(original.path_wear.stage_at(cell) == loaded.path_wear.stage_at(cell), "%s: wear stage at %s" % [label, cell])
		_check(is_equal_approx(original.pathfinding.speed_factor(cell), loaded.pathfinding.speed_factor(cell)), "%s: stage speed at %s" % [label, cell])
	_check(loaded.path_wear.stage_at(WORN_B) > 0, label + ": worn tile still worn")
	var ga := original.worker_system.workplaces.growth
	var gb := loaded.worker_system.workplaces.growth
	_check(gb.is_growing(SAPLING_CELL), label + ": sapling still growing")
	_check(absf(ga.time_left(SAPLING_CELL) - gb.time_left(SAPLING_CELL)) < 0.01,
			"%s: growth timer %f vs %f" % [label, ga.time_left(SAPLING_CELL), gb.time_left(SAPLING_CELL)])
	_check(gb.time_left(SAPLING_CELL) > 0.0 and gb.time_left(SAPLING_CELL) < 180.0, label + ": timer partly run")


# ---------- tests ----------

func _test_dictionary_round_trip(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx)
	_check(data.has("version"), "dictionary has a version")
	_compare(session, SaveLoadService.from_dictionary(data, ctx), ctx, "dictionary")


func _test_file_round_trip(session: GameSession, ctx: SaveContext) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	_check(not SaveLoadService.has_save(TEST_PATH), "no save before saving")
	_check(SaveLoadService.save_game(session, ctx, TEST_PATH), "save_game succeeds")
	_check(SaveLoadService.has_save(TEST_PATH), "has_save after saving")
	_compare(session, SaveLoadService.load_game(ctx, TEST_PATH), ctx, "file")


func _test_json_text_round_trip(session: GameSession, ctx: SaveContext) -> void:
	var text := JSON.stringify(SaveLoadService.to_dictionary(session, ctx))
	var parsed: Variant = JSON.parse_string(text)
	_check(parsed is Dictionary, "saved text parses as a dictionary")
	if parsed is Dictionary:
		_compare(session, SaveLoadService.from_dictionary(parsed, ctx), ctx, "json text")


func _test_loaded_workers_idle(session: GameSession, ctx: SaveContext) -> void:
	var loaded := SaveLoadService.from_dictionary(SaveLoadService.to_dictionary(session, ctx), ctx)
	if loaded == null:
		_check(false, "idle check: load returned a session")
		return
	for worker in loaded.worker_system.workers:
		_check(worker.job == null, "%s has no job after loading" % worker.display_name)
		if worker.workplace == null:
			_check(worker.task == null, "%s has no task after loading" % worker.display_name)
			_check(worker.state == Worker.State.IDLE, "%s is IDLE after loading" % worker.display_name)
		else:
			# Assigned workers walk to work on their own (assigning gives them GoToWorkTask).
			var ok := worker.state == Worker.State.TO_WORKPLACE or worker.state == Worker.State.AT_WORKPLACE
			_check(ok, "%s heads for its workplace after loading" % worker.display_name)
	_check(loaded.worker_system.board.jobs.is_empty() if "jobs" in loaded.worker_system.board else true, "no jobs after loading")


func _finished_names(state: GameState) -> Array[String]:
	var names: Array[String] = []
	for building in state.buildings:
		if not building.is_under_construction() and not building.type.is_pile:
			names.append(building.display_name)
	return names


func _test_version_1_save(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx).duplicate(true)
	data["version"] = 1
	for entry in data["buildings"]:
		entry.erase("name")
	for entry in data["workers"]:
		entry.erase("hunger")
		entry.erase("skills")
		for key in ["gender", "age", "traits", "last_meal", "hours_since_meal"]:
			entry.erase(key)
	var loaded := SaveLoadService.from_dictionary(data, ctx)
	_check(loaded != null, "version 1 save loads")
	if loaded == null:
		return
	_check(loaded.worker_system.workers.all(func(w: Worker) -> bool: return w.skills.xp.is_empty()), "a save without skills gives workers no experience")
	for worker in loaded.worker_system.workers:
		var female_name := worker.display_name.get_slice(" ", 0) in worker.type.female_name_list.names
		_check(worker.is_female() == female_name, "an old save guesses %s's gender from the name" % worker.display_name)
		_check(worker.age >= worker.type.min_age and worker.age <= worker.type.max_age, "an old save rolls an age in range")
		_check(worker.last_meal == null and worker.hours_since_meal < 0.0, "an old save has no last meal")
	var names := _finished_names(loaded.state)
	var seen := {}
	for building_name in names:
		_check(not building_name.is_empty(), "version 1: finished building has a name")
		_check(not seen.has(building_name), "version 1: name '%s' is unique" % building_name)
		seen[building_name] = true
	_check(names.has("Woodcutter 1"), "version 1: woodcutter gets a fresh name (needs next_name_for from the naming step)")
	for worker in loaded.worker_system.workers:
		_check(is_equal_approx(worker.hunger, ctx.hunger_def.max_hunger), "version 1: %s starts with full hunger" % worker.display_name)


func _test_version_2_names(session: GameSession, ctx: SaveContext) -> void:
	var loaded := SaveLoadService.from_dictionary(SaveLoadService.to_dictionary(session, ctx), ctx)
	_check(loaded != null and loaded.state.buildings.size() == session.state.buildings.size(), "version 2 save loads")
	if loaded == null:
		return
	for i in mini(session.state.buildings.size(), loaded.state.buildings.size()):
		_check(session.state.buildings[i].display_name == loaded.state.buildings[i].display_name,
				"version 2: name of building %d: '%s' vs '%s'" % [i, session.state.buildings[i].display_name, loaded.state.buildings[i].display_name])


func _test_non_default_name_kept(ctx: SaveContext) -> void:
	var small := _make_session(ctx)
	var state := small.state
	var first: PlacedBuilding = null
	for building in state.buildings:
		if building.type == _woodcutter:
			first = building
	var second := state.add_building(_woodcutter, _spot(state, _woodcutter, Vector2i(14, 8)), 0)
	state.remove_building(first)
	_check(second.display_name == "Woodcutter 2", "setup: second woodcutter is 'Woodcutter 2' (needs the naming step), got '%s'" % second.display_name)
	var loaded := SaveLoadService.from_dictionary(SaveLoadService.to_dictionary(small, ctx), ctx)
	_check(loaded != null, "non-default name: load returned a session")
	if loaded == null:
		return
	var found := false
	for building in loaded.state.buildings:
		if building.type == _woodcutter:
			found = true
			_check(building.display_name == second.display_name, "non-default name kept: '%s'" % building.display_name)
	_check(found, "non-default name: woodcutter loaded")


func _test_too_new_save(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx).duplicate(true)
	data["version"] = SaveLoadService.SAVE_VERSION + 1
	_check(SaveLoadService.from_dictionary(data, ctx) == null, "too-new save is refused")
	var message := SaveLoadService.last_error
	_check(message.contains("newer version"), "too-new message is clear: '%s'" % message)
	_check(message.contains(str(SaveLoadService.SAVE_VERSION + 1)) and message.contains(str(SaveLoadService.SAVE_VERSION)), "too-new message names both versions")
	_write_text(TEST_PATH, JSON.stringify(data))
	_check(SaveLoadService.load_game(ctx, TEST_PATH) == null, "too-new save (file) is refused")
	_check(SaveLoadService.last_error.contains("newer version"), "too-new message after load_game")
	_check(SaveLoadService.from_dictionary(SaveLoadService.to_dictionary(session, ctx), ctx) != null, "a good save loads")
	_check(SaveLoadService.last_error.is_empty(), "no error after a good load")
	_check(SaveLoadService.SAVE_VERSION == 4, "save version is 4")
	_check(SaveLoadService.is_supported_version(1) and SaveLoadService.is_supported_version(2) and SaveLoadService.is_supported_version(3), "versions 1 to 3 supported")
	_check(SaveLoadService.is_supported_version(4) and not SaveLoadService.is_supported_version(5), "version 4 is the newest")
	_check(not SaveLoadService.is_supported_version(0), "version 0 not supported")


func _test_bad_files(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx)
	var wrong := data.duplicate(true)
	wrong["version"] = 9999
	_check(SaveLoadService.from_dictionary(wrong, ctx) == null, "wrong version (dictionary) gives null")
	_write_text(TEST_PATH, JSON.stringify(wrong))
	_check(SaveLoadService.load_game(ctx, TEST_PATH) == null, "wrong version (file) gives null")
	_write_text(TEST_PATH, "this is not json {{{")
	_check(SaveLoadService.load_game(ctx, TEST_PATH) == null, "garbage file gives null")
	_write_text(TEST_PATH, "[1, 2, 3]")
	_check(SaveLoadService.load_game(ctx, TEST_PATH) == null, "json that is not an object gives null")
	_check(SaveLoadService.load_game(ctx, "user://saves/does_not_exist.json") == null, "missing file gives null")
	_check(SaveLoadService.from_dictionary({}, ctx) == null, "empty dictionary gives null")


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "can write " + path)
	if file != null:
		file.store_string(text)
		file.close()


func _test_loaded_game_keeps_running(session: GameSession, ctx: SaveContext) -> void:
	var loaded := SaveLoadService.from_dictionary(SaveLoadService.to_dictionary(session, ctx), ctx)
	if loaded == null:
		_check(false, "keeps running: load returned a session")
		return
	var before := loaded.worker_system.workers.size()
	for i in 200:
		loaded.worker_system.tick(0.05)
		loaded.worker_system.move_workers(0.05)
		loaded.hunger_system.tick(loaded.worker_system.workers, 0.05)
	_check(loaded.worker_system.workers.size() == before, "worker count unchanged after running")


# ---------- safe saving and data changes ----------

## A removed building id (the first building, the storehouse) must not shift homes and workplaces.
func _test_unknown_building_keeps_indexes(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx).duplicate(true)
	data["buildings"][0]["type"] = "no_such_building"
	var loaded := SaveLoadService.from_dictionary(data, ctx)
	_check(loaded != null, "unknown building id: load returned a session")
	if loaded == null:
		return
	_check(loaded.state.buildings.size() == session.state.buildings.size() - 1, "unknown building id: only that building is skipped")
	_check(_worker_texts(session.worker_system) == _worker_texts(loaded.worker_system), "unknown building id: homes and workplaces stay right")


func _test_generator_version(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx).duplicate(true)
	_check(data["world"]["generator_version"] == MapGenerator.GENERATOR_VERSION, "save stores the generator version")
	data["world"]["generator_version"] = MapGenerator.GENERATOR_VERSION + 1
	_check(SaveLoadService.from_dictionary(data, ctx) == null, "other generator version is refused")
	_check(SaveLoadService.last_error.contains("map generator"), "generator message is clear: '%s'" % SaveLoadService.last_error)
	data["world"].erase("generator_version")
	_check(SaveLoadService.from_dictionary(data, ctx) != null, "a save without a generator version still loads")


func _test_save_leaves_no_tmp_file(session: GameSession, ctx: SaveContext) -> void:
	_check(SaveLoadService.save_game(session, ctx, TEST_PATH), "save over an existing file succeeds")
	_check(not FileAccess.file_exists(TEST_PATH + ".tmp"), "no .tmp file is left after saving")
	_check(SaveLoadService.load_game(ctx, TEST_PATH) != null, "the file saved over loads")


# ---------- fields and seasons ----------

func _field_text(session: GameSession, cell: Vector2i) -> String:
	var fields := session.state.fields
	var field_owner := fields.owner_of(cell)
	var crop := fields.crop_of(cell)
	return "%s field=%s owner=%s state=%d crop=%s growth=%.3f" % [cell, fields.is_field(cell), field_owner.grid_position if field_owner != null else "none",
			fields.crop_state(cell), crop.id if crop != null else "-", fields.growth(cell)]


func _compare_fields(original: GameSession, loaded: GameSession, label: String) -> void:
	_check(_field_cells.size() == 4, label + ": the test has four field tiles")
	for cell in _field_cells:
		_check(_field_text(original, cell) == _field_text(loaded, cell), "%s: field %s vs %s" % [label, _field_text(original, cell), _field_text(loaded, cell)])
		_check(loaded.state.map.get_tile(cell.x, cell.y) == MapData.Tile.FIELD, "%s: field tile %s is FIELD" % [label, cell])
	if _field_cells.size() < 4:
		return
	var fields := loaded.state.fields
	_check(fields.crop_state(_field_cells[0]) == FieldService.CropState.UNPLOWED, label + ": unplowed kept")
	_check(fields.crop_state(_field_cells[1]) == FieldService.CropState.PLOWED, label + ": plowed kept")
	_check(fields.crop_state(_field_cells[2]) == FieldService.CropState.GROWING, label + ": growing kept")
	_check(fields.growth(_field_cells[2]) > 0.0 and fields.growth(_field_cells[2]) < 1.0, label + ": growth is partway")
	_check(fields.crop_state(_field_cells[3]) == FieldService.CropState.RIPE, label + ": ripe kept")
	_check(fields.owner_of(_field_cells[0]) != null and fields.owner_of(_field_cells[0]).type == _farmhouse, label + ": owner is the farmhouse")
	var season_a := original.state.clock.season()
	var season_b := loaded.state.clock.season()
	_check((season_a == null) == (season_b == null), label + ": season presence")
	if season_a != null and season_b != null:
		_check(season_a.id == season_b.id, label + ": same season after load")


func _test_fields(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx)
	_check(data.has("fields") and data["fields"] is Array and data["fields"].size() == 4, "dictionary has four field entries")


func _test_version_2_without_fields(session: GameSession, ctx: SaveContext) -> void:
	var data := SaveLoadService.to_dictionary(session, ctx).duplicate(true)
	data["version"] = 2
	data.erase("fields")
	var loaded := SaveLoadService.from_dictionary(data, ctx)
	_check(loaded != null, "version 2 save without fields loads")
	if loaded == null:
		return
	for cell in _field_cells:
		_check(loaded.state.fields.owner_of(cell) == null, "version 2: no field owner at %s" % cell)
