extends SceneTree
## A tool, not a test: plays a recording, says where it ends up and saves that moment into the
## Load screen as "Replay". Run it with the same version of the game that made the recording:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/replay.gd -- <file> [frames]
## <file> defaults to the last recording on this computer. [frames] stops the replay early, to
## look at the village just before the bug.

const Replay := preload("res://tests/replay_session.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0] if args.size() > 0 else ActionRecorder.PATH
	var stop := int(args[1]) if args.size() > 1 else 0
	var replay := Replay.new()
	var fine: bool = await replay.play(self, path, stop)
	for problem in replay.problems:
		print("PROBLEM: %s" % problem)
	if replay.main != null:
		var clock: GameClock = replay.main.game_state.clock
		print("Played %d frames and %d actions, up to %s, %d settlers" % [replay.frames,
				replay.commands, clock.describe_with_season(), replay.main.worker_system.workers.size()])
		replay.main.saves.save_to_slot("replay", "Replay")
	quit(0 if fine else 1)
