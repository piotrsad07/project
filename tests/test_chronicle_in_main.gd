extends SceneTree
## The chronicle in the real Main scene: founding line, C key scroll, Story tab, save and load.
## Run: godot --headless --path . -s res://tests/test_chronicle_in_main.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var state: GameState = main.get("game_state")
	var system: WorkerSystem = main.get("worker_system")
	_check(state.chronicle.entries.size() == 1 and state.chronicle.entries[0].people.size() == system.workers.size(), "a new game records the founding")
	var panel: ChroniclePanel = main.get_node("UI/ChroniclePanel")
	_press(&"toggle_chronicle")
	await process_frame
	_check(panel.is_open() and panel.line_texts()[0] == "Day 1", "C opens the scroll, day first")
	_press(&"toggle_chronicle")
	await process_frame
	_check(not panel.is_open(), "C closes it")
	var settler: SettlerPanel = main.get_node("UI/SettlerPanel")
	settler.show_worker(system.workers[0])
	_check(settler.story_texts().size() == 1 and settler.story_texts()[0].contains("founded"), "Story tab shows the founding")
	state.chronicle.add(&"feast", "They danced.", [system.workers[0]])
	_check(settler.story_texts().size() == 2, "Story tab updates")
	_check(main.call("save_to_slot", "chronicle_test", "Test"), "saved")
	var session := SaveLoadService.load_slot(main.call("_make_save_context"), "chronicle_test")
	_check(session != null and session.state.chronicle.entries.size() == 2, "chronicle survives a save")
	DirAccess.remove_absolute(SaveSlots.slot_path("chronicle_test"))
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
