class_name ActionRecorder
extends RefCounted
## Writes down a play session so a bug can be played again: how the village began (new or
## loaded), the seed of the dice, every frame's game time and every player command, in order.
## One JSON object per line, written out as the game runs, so a crash loses at most a second.

const DIR: String = "user://replays"
const PATH: String = "user://replays/last_session.jsonl"
const PREVIOUS_PATH: String = "user://replays/previous_session.jsonl"
const FORMAT: int = 1
## Frames are gathered into one line of this many before they are written.
const FRAMES_PER_LINE: int = 60

var _file: FileAccess
var _state: GameState
var _system: WorkerSystem
var _frames: Array[int] = []


## Starts a new file. `start` says how the village began, `dice_seed` what seeded the dice.
## The last recording is kept beside it. Returns false if the file can't be written.
func start(opening: Dictionary, dice_seed: int, state: GameState, system: WorkerSystem, path: String = PATH) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if path == PATH and FileAccess.file_exists(PATH):
		DirAccess.rename_absolute(PATH, PREVIOUS_PATH)
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		return false
	_state = state
	_system = system
	_write({"format": FORMAT, "start": opening, "dice": dice_seed})
	_state.command_accepted.connect(_on_command)
	return true


func is_recording() -> bool:
	return _file != null


## One frame in which game time passed, in millionths of a second of real time.
func frame(microseconds: int) -> void:
	if _file == null:
		return
	_frames.append(microseconds)
	if _frames.size() >= FRAMES_PER_LINE:
		_write_frames()


func stop() -> void:
	if _file == null:
		return
	_write_frames()
	_file.close()
	_file = null


## Seeds every set of dice in the game from one number, so a replay rolls the same.
static func seed_dice(dice_seed: int, holders: Array) -> void:
	for i in holders.size():
		if holders[i] != null:
			holders[i].rng.seed = dice_seed * 31 + i


func _on_command(command: Command) -> void:
	if _file == null:
		return
	_write_frames()
	var entry := CommandCodec.encode(command, _state, _system)
	if entry.is_empty():
		entry = {"unknown": (command.get_script() as GDScript).resource_path}
	_write(entry)


func _write_frames() -> void:
	if _frames.is_empty():
		return
	_write({"f": _frames})
	_frames.clear()


func _write(line: Dictionary) -> void:
	_file.store_line(JSON.stringify(line))
	_file.flush()
