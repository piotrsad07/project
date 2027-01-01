extends RefCounted
## Test helper (not a test). Plays an action recording (see ActionRecorder) in the real Main
## scene. Used by replay.gd and test_action_replay.gd.


var main: Node
## What went differently from the recording (empty when all is well).
var problems: Array[String] = []
var frames := 0
var commands := 0


## Plays the whole file. Stops early after `stop_after_frames` frames if that is above 0.
func play(tree: SceneTree, path: String, stop_after_frames: int = 0) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		problems.append("can't open %s" % path)
		return false
	var header: Variant = JSON.parse_string(file.get_line())
	if not header is Dictionary or int(header.get("format", 0)) != ActionRecorder.FORMAT:
		problems.append("not a recording this game can read")
		return false
	if not await _begin(tree, header):
		return false
	main.auto_pause_enabled = false
	var services: Dictionary = main.command_services()
	while not file.eof_reached():
		var line := file.get_line()
		# A game that crashed may have left half a line at the end.
		var entry: Variant = null if line.is_empty() else JSON.parse_string(line)
		if not entry is Dictionary:
			continue
		if entry.has("f"):
			for microseconds: float in entry["f"]:
				main.step_frame(int(microseconds))
				main.game_state.letters.update(main.game_state.clock)
				frames += 1
				if stop_after_frames > 0 and frames >= stop_after_frames:
					return problems.is_empty()
		else:
			_run_command(entry, services)
	return problems.is_empty()


func _begin(tree: SceneTree, header: Dictionary) -> bool:
	var scene := load("res://scenes/Main.tscn") as PackedScene
	var start: Dictionary = header["start"]
	WorkerProfiles.neutral_stats = bool(start.get("neutral_stats", false))
	Main.pending_dice_seed = int(header["dice"])
	if start.has("save"):
		var reader: Node = scene.instantiate()
		var session := SaveLoadService.from_dictionary(JSON.parse_string(start["save"]), reader.saves.make_save_context())
		reader.free()
		if session == null:
			problems.append("the starting save can't be loaded: %s" % SaveLoadService.last_error)
			return false
		session.source_text = start["save"]
		Main.pending_session = session
		MapView.pending_map = session.state.map
		MapView.pending_settings = session.settings
	else:
		MapView.pending_seed = int(start["map_seed"])
		Main.pending_start = load(start["start"])
		Main.pending_identity = VillageIdentity.from_dictionary(start.get("village"))
		Main.pending_difficulty = SaveLoadService.DIFFICULTIES.find(StringName(str(start.get("difficulty", ""))))
	main = scene.instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	tree.root.add_child(main)
	await tree.process_frame
	return true


func _run_command(entry: Dictionary, services: Dictionary) -> void:
	commands += 1
	var state: GameState = main.game_state
	state.letters.update(state.clock)
	var command := CommandCodec.decode(entry, state, main.worker_system, services)
	if command == null:
		problems.append("command %d can't be rebuilt: %s" % [commands, entry])
	elif not state.execute(command):
		problems.append("command %d (%s) was refused at %s" % [commands, entry.get("c"), state.clock.describe()])
