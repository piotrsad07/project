extends SceneTree
## Save slots: safe names, saving under a new name, overwriting, listing (newest first, with the
## name and game time), damaged files, deleting, loading a slot. Test files are called
## "test_slot_*" and are deleted at the end.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_save_slots.gd

const PREFIX := "test_slot_"

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_cleanup()
	_test_names()
	var ctx := _make_context()
	var session := _make_session(ctx)
	_test_save_and_overwrite(session, ctx)
	_test_list_order_and_damaged()
	_test_load_and_delete(session, ctx)
	_test_info_and_picture(session, ctx)
	_cleanup()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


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
	return ctx


func _make_session(ctx: SaveContext) -> GameSession:
	var settings: MapSettings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	settings.width = 20
	settings.height = 20
	var session := GameSession.new()
	session.settings = settings
	session.state = GameState.new(MapGenerator.generate(settings))
	session.state.rules = ctx.game_rules
	session.state.clock = GameClock.new(ctx.clock_def)
	session.pathfinding = PathfindingService.new(session.state, ctx.terrain_catalog)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, ctx.path_wear_def)
	session.worker_system.wear = session.path_wear
	session.hunger_system = HungerSystem.new(ctx.hunger_def, ctx.clock_def.seconds_per_game_hour)
	return session


func _test_info_and_picture(session: GameSession, ctx: SaveContext) -> void:
	var slot := PREFIX + "info"
	session.state.ranks.catalog = load("res://data/rank_catalog.tres")
	session.picture = SavePicture.encode(Image.create_empty(640, 360, false, Image.FORMAT_RGBA8))
	_check(SaveLoadService.save_slot(session, ctx, slot), "saving with a picture")
	var entry := _find(slot)
	_check(entry["people"] == session.worker_system.workers.size(), "the list counts the people")
	_check(entry["rank"] == "Hamlet", "the list names the rank (%s)" % entry["rank"])
	var picture := SavePicture.decode(entry["picture"])
	_check(picture != null and picture.get_size() == Vector2(192, 108), "the picture comes back shrunk")
	_check(SaveLoadService.load_slot(ctx, slot) != null, "a save with a picture loads")
	# A save from before pictures and ranks.
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSlots.slot_path(slot)))
	data.erase("rank")
	data["meta"].erase("picture")
	var file := FileAccess.open(SaveSlots.slot_path(slot), FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	entry = _find(slot)
	_check(entry["valid"] and entry["rank"] == "" and entry["picture"] == "" and entry["people"] >= 0, "an older save lists without rank or picture")
	_check(SavePicture.decode("") == null and SavePicture.decode("nonsense") == null, "no picture from empty or junk text")
	SaveSlots.delete(slot)
	session.picture = ""


func _test_names() -> void:
	_check(SaveSlots.sanitize("  My save  ") == "My save", "names are trimmed")
	_check(SaveSlots.sanitize("a/b\\c:d*e?f") == "a_b_c_d_e_f", "bad characters become _")
	_check(SaveSlots.sanitize("../../evil") == "______evil", "a path can't climb out of the folder")
	_check(SaveSlots.sanitize("").is_empty() and SaveSlots.sanitize("   ").is_empty() and SaveSlots.sanitize("///").is_empty(), "empty names are refused")
	_check(SaveSlots.sanitize("x".repeat(100)).length() == SaveSlots.MAX_NAME_LENGTH, "names are cut to the longest allowed")
	_check(SaveSlots.slot_path("My save") == "user://saves/My save.json", "slot path")
	_check(SaveSlots.slot_path("").is_empty(), "no path for an empty name")
	_check(SaveSlots.slot_path(SaveSlots.QUICK_NAME) == SaveLoadService.QUICKSAVE_PATH, "the quick slot is the K/L file")


func _test_save_and_overwrite(session: GameSession, ctx: SaveContext) -> void:
	var slot := PREFIX + "one"
	_check(not SaveSlots.exists(slot), "no file at first")
	_check(SaveLoadService.save_slot(session, ctx, slot, "My first save"), "saving under a new name works")
	_check(SaveSlots.exists(slot), "the file exists")
	var entry := _find(slot)
	_check(not entry.is_empty() and entry["valid"] and entry["name"] == "My first save", "the list shows the name")
	_check(entry.get("when", "") == session.state.clock.describe(), "the list shows the game time")
	session.state.clock.total_hours += 5.0
	_check(SaveLoadService.save_slot(session, ctx, slot, "Renamed"), "saving again overwrites")
	var entry2 := _find(slot)
	_check(entry2["name"] == "Renamed" and entry2["when"] == session.state.clock.describe(), "the file now holds the newer game time")
	_check(not SaveLoadService.save_slot(session, ctx, "///", "x"), "a name with nothing usable is refused")
	_check(SaveLoadService.save_slot(session, ctx, PREFIX + "plain"), "no display name: the slot name is shown")
	_check(_find(PREFIX + "plain")["name"] == PREFIX + "plain", "the slot name is the fallback")


func _test_list_order_and_damaged() -> void:
	_write(PREFIX + "old", JSON.stringify({"version": SaveLoadService.SAVE_VERSION, "meta": {"name": "Old", "when": "Day 1, 06:00", "saved_at": 100}}))
	_write(PREFIX + "new", JSON.stringify({"version": SaveLoadService.SAVE_VERSION, "meta": {"name": "New", "when": "Day 9, 06:00", "saved_at": 4000000000}}))
	_write(PREFIX + "bad", "this is not json")
	_write(PREFIX + "wrong", JSON.stringify({"version": 999}))
	var mine := _mine()
	var slots: Array[String] = []
	for entry in mine:
		slots.append(entry["slot"])
	_check(slots.find(PREFIX + "new") < slots.find(PREFIX + "old"), "newest first")
	_check(slots[0] == PREFIX + "new", "the newest save is at the top")
	_check(not _find(PREFIX + "bad")["valid"] and not _find(PREFIX + "wrong")["valid"], "damaged and wrong-version files are marked not valid")
	_check(_find(PREFIX + "old")["valid"], "a good file is valid")


func _test_load_and_delete(session: GameSession, ctx: SaveContext) -> void:
	var slot := PREFIX + "one"
	var loaded := SaveLoadService.load_slot(ctx, slot)
	_check(loaded != null and is_equal_approx(loaded.state.clock.total_hours, session.state.clock.total_hours), "loading a slot gives the saved game")
	_check(SaveLoadService.load_slot(ctx, PREFIX + "bad") == null, "a damaged file loads as null")
	_check(SaveLoadService.load_slot(ctx, PREFIX + "missing") == null, "a missing slot loads as null")
	_check(SaveLoadService.load_slot(ctx, "") == null, "an empty name loads as null")
	_check(SaveSlots.delete(PREFIX + "bad"), "a damaged file can be deleted")
	_check(SaveSlots.delete(slot) and not SaveSlots.exists(slot), "deleting removes the file")
	_check(not SaveSlots.delete(slot), "deleting again does nothing")
	_check(_find(slot).is_empty(), "it is gone from the list")


func _mine() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in SaveSlots.list():
		if String(entry["slot"]).begins_with(PREFIX):
			result.append(entry)
	return result


func _find(slot: String) -> Dictionary:
	for entry in _mine():
		if entry["slot"] == slot:
			return entry
	return {}


func _write(slot: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(SaveSlots.DIR)
	var file := FileAccess.open(SaveSlots.slot_path(slot), FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _cleanup() -> void:
	for entry in SaveSlots.list():
		if String(entry["slot"]).begins_with(PREFIX):
			SaveSlots.delete(entry["slot"])
