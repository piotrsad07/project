extends SceneTree
## Saves kept from released versions (tests/saves/) must still load, with everyone and everything
## in them, and go on playing. A save from before the last map generator change must instead be
## refused with a clear message. Add a new one with make_village.gd (out=res://tests/saves/...)
## whenever a version is given to friends; never remake an old one.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_old_saves.gd

const DIR := "res://tests/saves"
## Frames of a tenth of a second played after loading: about half a game day.
const FRAMES := 1200

var _failures: int = 0


class ErrorCatcher extends Logger:
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			errors.append("%s:%d in %s: %s %s" % [file.get_file(), line, function, code, rationale])

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var names := Array(DirAccess.get_files_at(DIR)).filter(func(n: String) -> bool: return n.ends_with(".json"))
	_check(names.size() >= 2, "there are old saves to try %s" % [names])
	for file_name: String in names:
		await _try_save(DIR.path_join(file_name))
	_check(catcher.errors.is_empty(), "no script errors %s" % [catcher.errors.slice(0, 3)])
	OS.remove_logger(catcher)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _try_save(path: String) -> void:
	var file_name := path.get_file()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var scene := load("res://scenes/Main.tscn") as PackedScene
	var reader: Node = scene.instantiate()
	var session := SaveLoadService.load_game(reader.saves.make_save_context(), path)
	reader.free()
	if int(data.get("generator_version", 0)) < MapGenerator.GENERATOR_VERSION:
		_check(session == null and "map generator" in SaveLoadService.last_error,
				"%s: refused, it has an older map %s" % [file_name, SaveLoadService.last_error])
		return
	_check(session != null, "%s loads %s" % [file_name, SaveLoadService.last_error])
	if session == null:
		return
	Main.pending_session = session
	MapView.pending_map = session.state.map
	MapView.pending_settings = session.settings
	var main: Node = scene.instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await process_frame
	var state: GameState = main.game_state
	var settlers: int = main.worker_system.workers.size()
	_check(settlers == (data["workers"] as Array).size(), "%s: all %d settlers are there" % [file_name, settlers])
	_check(state.buildings.size() == (data["buildings"] as Array).size(),
			"%s: all %d buildings are there" % [file_name, state.buildings.size()])
	var before := state.clock.total_hours
	state.clock.paused = false
	for i in FRAMES:
		main.step_frame(100000)
	_check(state.clock.total_hours > before + 5.0, "%s: the village goes on (%s)" % [file_name, state.clock.describe()])
	main.free()


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
