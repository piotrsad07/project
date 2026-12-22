extends SceneTree
## One whole year of the real game with every feature on (winter fuel, feast, illness, healer,
## fire, wells, tools, friendships, letters, chronicle, evenings), played by the scripted
## village in year_village.gd on a fixed map. A save made in winter must load again.
## It never writes a save file. Takes about two minutes.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_full_year.gd

const YearVillage = preload("res://tests/year_village.gd")
const SEED := 12345


## Catches script errors raised while the year runs, so a crash can't pass silently.
class ErrorCatcher extends Logger:
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			errors.append("%s:%d in %s: %s %s" % [file.get_file(), line, function, code, rationale])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _failures: int = 0
var _catcher := ErrorCatcher.new()


func _initialize() -> void:
	OS.add_logger(_catcher)
	_warn_if_the_start_is_short()
	var village := YearVillage.new()
	await village.start(self, SEED, false, true)
	var state := village.state
	var days := state.clock.def.season_catalog.days_per_year()
	var season_hours := float(state.clock.def.hours_per_day * days) / 4.0

	village.play(season_hours * 3.5)   # to the middle of winter
	_check(String(state.clock.season().id) == "winter", "the save is made in winter")
	_check_save(village)
	village.play(season_hours * 0.5)
	print(village.summary())

	var names := village.seasons.map(func(s: Dictionary) -> String: return s["name"])
	_check(names == ["spring", "summer", "autumn", "winter", "spring"], "all four seasons passed %s" % str(names))
	_check(state.clock.year() == 2, "the year ends in year 2")
	for id in ["storehouse", "woodcutter", "forager_hut", "farmhouse"]:
		_check(state.buildings.any(func(b: PlacedBuilding) -> bool: return String(b.type.id) == id), "the village has a %s" % id)
	_check(village.system.workers.size() >= 4, "the village did not shrink (%d settlers)" % village.system.workers.size())
	_check(village.feast_report != "", "the harvest feast was held")
	var winter: Dictionary = village.seasons[3]
	_check(winter["fuel_need"] > 0, "houses needed firewood in winter (%d)" % winter["fuel_need"])
	_check(winter["cold_house_days"] == 0, "no house went cold (%d house-days)" % winter["cold_house_days"])
	_check(not state.chronicle.entries.is_empty(), "the chronicle has entries")
	_check(village.stuck_reports.is_empty(), "nobody stuck on one task %s" % str(village.stuck_reports.slice(0, 5)))
	_check(village.hungry_reports.is_empty(), "nobody stays hungry at work with food stored %s" % str(village.hungry_reports.slice(0, 5)))
	_check(_catcher.errors.is_empty(), "no script errors %s" % str(_catcher.errors.slice(0, 3)))
	village.close()
	OS.remove_logger(_catcher)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## Not a failure (the numbers are Sir's to change), but it must be seen: see STARTING_WOOD.
func _warn_if_the_start_is_short() -> void:
	var start: StartSettings = load("res://data/start_settings.tres")
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var needed: int = (load("res://data/buildings/storehouse.tres") as BuildingDef).cost[wood] \
			+ (load("res://data/buildings/woodcutter.tres") as BuildingDef).cost[wood]
	if start.starting_amounts.get(wood, 0) < needed:
		print("WARNING: a new game starts with %d wood, but the storehouse and the woodcutter need %d (ruins can make up the rest)."
				% [start.starting_amounts.get(wood, 0), needed])


## The running game turned into save data and read back, without touching any file.
func _check_save(village: YearVillage) -> void:
	var main: Node = village.main
	var session := GameSession.new()
	session.settings = main.get_node("MapView").settings
	session.state = village.state
	session.pathfinding = main.pathfinding
	session.worker_system = village.system
	session.path_wear = main.path_wear
	session.hunger_system = main.hunger_system
	session.social = main.social
	session.warmth_system = main.warmth_system
	var ctx: SaveContext = main._make_save_context()
	var text := JSON.stringify(SaveLoadService.to_dictionary(session, ctx))
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(text), ctx)
	_check(loaded != null, "the winter save loads (%s)" % SaveLoadService.last_error)
	if loaded == null:
		return
	_check(loaded.worker_system.workers.size() == village.system.workers.size() \
			and loaded.state.buildings.size() == village.state.buildings.size(),
			"the loaded game has the same settlers and buildings")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
