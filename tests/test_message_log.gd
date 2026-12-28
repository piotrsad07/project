extends SceneTree
## Message log: news from the game, the size limit, saving, and damaged saves.
## Run: godot --headless --path . -s res://tests/test_message_log.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var state: GameState = main.get("game_state")
	var system: WorkerSystem = main.get("worker_system")
	var label: MessageLabel = main.get_node("UI/MessageLabel")
	var who := system.workers[0]
	var kinds := state.messages.def.kinds

	system.life.news.emit("%s wishes for bread" % who.display_name, who)
	var entry: MessageEntry = state.messages.entries[-1]
	_check(entry.kind == &"village" and entry.settler_id == who.settler_id, "village news is logged with its settler")
	_check(label.text == entry.text and label.is_clickable(), "and shown, clickable")
	var house := state.buildings[0]
	system.fire.fire_put_out.emit(house)
	_check(state.messages.entries[-1].cell == house.grid_position, "news about a building keeps its tile")
	state.legacy.named.append("death")  # the death spot's new place name is its own line (test_legacy)
	var before := state.messages.entries.size()
	system.life.news.emit("Old Tom, 70, laid to rest on day 3", who)
	system.life.died.emit(who, "Old Tom, 70, laid to rest on day 3")
	_check(state.messages.entries.size() == before + 1 and state.messages.entries[-1].kind == &"death",
			"a death from old age is one line, kind death")
	for logged in state.messages.entries:
		_check(kinds.has(logged.kind), "kind %s is listed in the data" % logged.kind)
	main.call("save_to_slot", "message_test", "Test")
	_check(label.text == "Saved" and state.messages.entries[-1].text != "Saved", "tool feedback is not logged")

	var ctx: SaveContext = main.call("_make_save_context")
	var session := SaveLoadService.load_slot(ctx, "message_test")
	_check(session != null and session.state.messages.entries.size() == state.messages.entries.size(), "the log is saved")
	if session != null:
		var loaded: MessageEntry = session.state.messages.entries[-2]
		_check(loaded.cell == house.grid_position, "with its tiles")
	DirAccess.remove_absolute(SaveSlots.slot_path("message_test"))
	_check(not SaveValidator.is_well_formed({"messages": [{"text": 3}]}), "a damaged log is refused")

	for i in state.messages.def.capacity + 5:
		state.messages.add(&"village", "line %d" % i)
	_check(state.messages.entries.size() == state.messages.def.capacity, "the log has a limit")
	_check(state.messages.entries[-1].text == "line %d" % (state.messages.def.capacity + 4), "the oldest go first")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
