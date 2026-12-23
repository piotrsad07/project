extends SceneTree
## Action recording: every command can be written down, and playing a recording back ends in the
## same village as the session that made it, for a new game and for a loaded one.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_action_replay.gd

const Replay := preload("res://tests/replay_session.gd")
const Main := preload("res://scripts/main.gd")
const RECORDING := "user://test_replay.jsonl"
const SEED := 4242

var _failures: int = 0
var _main: Node
var _state: GameState
var _system: WorkerSystem
var _rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_test_every_command_is_listed()
	_rng.seed = 7
	var saved: String = await _test_new_game()
	await _test_loaded_game(saved)
	DirAccess.remove_absolute(RECORDING)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _test_every_command_is_listed() -> void:
	var missing: Array[String] = []
	var wrong: Array[String] = []
	for file_name in DirAccess.get_files_at("res://logic"):
		if not file_name.ends_with("_command.gd"):
			continue
		var command_name := file_name.get_basename()
		if not CommandCodec.ARGS.has(command_name):
			missing.append(command_name)
			continue
		var script := load("res://logic/" + file_name) as GDScript
		var takes := 0
		for method in script.get_script_method_list():
			if method["name"] == "_init":
				takes = (method["args"] as Array).size()
		if takes != CommandCodec.ARGS[command_name].size():
			wrong.append(command_name)
	_check(missing.is_empty(), "every command has a line in CommandCodec.ARGS %s" % [missing])
	_check(wrong.is_empty(), "each line names as many values as _init takes %s" % [wrong])


## Plays a short village, records it and returns its end as save text.
func _test_new_game() -> String:
	Main.pending_recording = RECORDING
	MapView.pending_seed = SEED
	await _open_main()
	await _play_village()
	var lived := _finish()
	var replayed := await _replay()
	_check(replayed == lived, "a new game replays to the same village")
	_report_difference(lived, replayed)
	return lived


func _test_loaded_game(saved: String) -> void:
	var reader: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	var session := SaveLoadService.from_dictionary(JSON.parse_string(saved), reader._make_save_context())
	reader.free()
	session.source_text = saved
	Main.pending_session = session
	MapView.pending_map = session.state.map
	MapView.pending_settings = session.settings
	Main.pending_recording = RECORDING
	await _open_main()
	_state.execute(SetGameSpeedCommand.new(_state.clock.def.speed_steps.back()))
	await _play_days(3)
	var lived := _finish()
	var replayed := await _replay()
	_check(lived != saved, "the loaded village went on living")
	_check(replayed == lived, "a loaded game replays to the same village")
	_report_difference(lived, replayed)


func _open_main() -> void:
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.set_process(false)   # the test hands out the frames; every view still runs its own
	_state = _main.game_state
	_system = _main.worker_system
	_check(_main.action_recorder.is_recording(), "the game records")


## Stops recording, takes the village as save text and closes the game.
func _finish() -> String:
	_main.action_recorder.stop()
	var text := _village_text(_main)
	_main.free()
	return text


func _replay() -> String:
	var replay := Replay.new()
	var fine: bool = await replay.play(self, RECORDING)
	_check(fine, "the replay has no problems %s" % [replay.problems.slice(0, 5)])
	print("  %d frames, %d commands" % [replay.frames, replay.commands])
	var text := _village_text(replay.main)
	replay.main.free()
	return text


func _village_text(main: Node) -> String:
	var session := GameSession.new()
	session.settings = main.get_node("MapView").settings
	session.state = main.game_state
	session.pathfinding = main.pathfinding
	session.worker_system = main.worker_system
	session.path_wear = main.path_wear
	session.hunger_system = main.hunger_system
	session.social = main.social
	session.warmth_system = main.warmth_system
	var data := SaveLoadService.to_dictionary(session, main._make_save_context())
	data.erase("meta")   # holds the real time of saving
	return JSON.stringify(data)


func _report_difference(lived: String, replayed: String) -> void:
	if lived == replayed:
		return
	var a: Dictionary = JSON.parse_string(lived)
	var b: Dictionary = JSON.parse_string(replayed)
	for key: String in a:
		if JSON.stringify(a[key]) != JSON.stringify(b.get(key)):
			print("  differs in: %s" % key)


## Frames of uneven length, as a real screen gives them.
func _frames(count: int) -> void:
	for i in count:
		_main.step_frame(_rng.randi_range(80000, 120000))
		_main.show_due_letter()
		if i % 10 == 9:
			await process_frame
		if _main.letter_scroll.visible:
			_main._on_letter_choice(_main.game_state.letters.waiting().choices.size() - 1)


func _play_days(days: int) -> void:
	var until := _state.clock.total_hours + days * _state.clock.def.hours_per_day
	while _state.clock.total_hours < until:
		await _frames(20)
		if _state.stranger != null:
			_state.execute(WelcomeStrangerCommand.new(_system))


func _play_village() -> void:
	_state.execute(SetGameSpeedCommand.new(_state.clock.def.speed_steps.back()))
	for id: String in ["house", "forager_hut", "woodcutter"]:
		_state.execute(AddResourcesCommand.new(_main._each_resource(20)))
		_place(id)
		await _frames(15)
	_place("house")
	await _frames(3)
	_check(_state.execute(UndoPlacementCommand.new()), "the last placement is undone")
	_state.execute(TogglePauseCommand.new())
	await _frames(5)
	_state.execute(TogglePauseCommand.new())
	await _play_days(2)
	var free: Array[Worker] = _system.workers.filter(func(w: Worker) -> bool: return _state.workplace_of(w) == null and not w.is_child())
	for building in _state.buildings:
		if not free.is_empty() and _state.execute(AssignWorkerCommand.new(free.front(), building)):
			free.pop_front()
	_state.execute(SetWorkPriorityCommand.new(_system.workers[0], WorkPriorities.Kind.values()[0], 1))
	_state.execute(RenameSettlerCommand.new(_system, _system.workers[0], "Ada", "Thorn"))
	await _play_days(12)
	_check(_system.workers.size() > 0, "settlers are alive after two weeks")


func _place(id: String) -> void:
	var type: BuildingDef
	for candidate in (load("res://data/building_catalog.tres") as BuildingCatalog).buildings:
		if candidate.id == StringName(id):
			type = candidate
	var middle: Vector2i = _state.buildings[0].grid_position
	for radius in range(3, 30):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if _state.execute(PlaceBuildingCommand.new(type, middle + Vector2i(dx, dy))):
					return
	_check(false, "found room for a %s" % id)
