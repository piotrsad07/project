extends SceneTree
## The settler list: happiness and hunger columns, pins (command, order, saving), search and
## filters, rows reused, and Esc and letter keys in the search box.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_settler_list.gd

var _failures: int = 0


func _initialize() -> void:
	seed(5)
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await process_frame
	var system: WorkerSystem = main.worker_system
	var state: GameState = main.game_state
	_test_columns_and_pins(system, state)
	_test_filters(system)
	_test_save(main)
	await _test_panel(main)
	main.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _test_columns_and_pins(system: WorkerSystem, state: GameState) -> void:
	var workers := system.workers
	for i in workers.size():
		workers[i].happiness = 40 + i
		workers[i].hunger = 90.0 - i
	var last: Worker = workers[workers.size() - 1]
	_check(SettlerList.sorted(workers, SettlerList.Column.HAPPINESS)[0] == workers[0], "unhappiest first")
	_check(SettlerList.sorted(workers, SettlerList.Column.HUNGER)[0] == last, "hungriest first")
	_check(SettlerList.cell(workers[0], SettlerList.Column.HAPPINESS) == "40", "happiness text")
	_check(state.execute(SetPinnedCommand.new(system, last, true)), "pinned")
	_check(not state.execute(SetPinnedCommand.new(system, last, true)), "not pinned twice")
	for reversed: bool in [false, true]:
		_check(SettlerList.sorted(workers, SettlerList.Column.HAPPINESS, reversed)[0] == last, "pinned stays on top")


func _test_filters(system: WorkerSystem) -> void:
	var worker: Worker = system.workers[0]
	_check(SettlerList.matches(worker, ""), "no filter")
	_check(SettlerList.matches(worker, " %s " % worker.display_name.left(3).to_upper()), "part of the name")
	_check(SettlerList.matches(worker, WorkerText.profession_name(worker)), "the job")
	_check(not SettlerList.matches(worker, "zzzz"), "no match")
	_check(SettlerList.matches(worker, "", true) == (worker.home == null), "no home")
	var skill: SkillDef = SettlerList.skills_of(system.workers)[0]
	worker.skills.passions.clear()
	_check(not SettlerList.matches(worker, "", false, skill), "no passion")
	worker.skills.passions[skill.id] = load("res://data/passions/burning.tres") as PassionDef
	_check(SettlerList.matches(worker, "", false, skill), "has the passion")


func _test_save(main: Node) -> void:
	var ctx: SaveContext = main.saves.make_save_context()
	var data := {}
	main.saves.save_paused_free(func(session: GameSession) -> bool:
		data.merge(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(loaded != null and loaded.worker_system.workers.filter(func(w: Worker) -> bool: return w.pinned).size() == 1, "the pin is saved")
	for entry: Dictionary in data["workers"]:
		entry.erase("pinned")
	var older := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(older != null and not older.worker_system.workers.any(func(w: Worker) -> bool: return w.pinned), "an older save loads with no pins")


func _test_panel(main: Node) -> void:
	main.process_mode = Node.PROCESS_MODE_INHERIT   # a disabled scene takes no input
	var list: SettlerListPanel = main.settler_list
	var system: WorkerSystem = main.worker_system
	var count := system.workers.size()
	list.open()
	list.finish_animation()
	await process_frame
	var buttons := list.name_buttons()
	_check(buttons.size() == count, "one row each")
	var worker: Worker = SettlerList.sorted(system.workers, SettlerList.Column.NAME)[count - 1]
	for other in system.workers:
		if other.pinned:
			main.game_state.execute(SetPinnedCommand.new(system, other, false))   # from the test above
	list.pin_button(worker).pressed.emit()
	_check(worker.pinned and list.name_buttons()[0].text == worker.display_name, "pin button moves them up")
	_check(list.name_buttons().has(buttons[0]), "rows are reused")
	list.pin_button(worker).pressed.emit()
	_check(not worker.pinned, "unpinned again")

	list.search_box().grab_focus()
	_key(KEY_J, "j")
	await process_frame
	_check(list.search_box().text == "j" and list.is_open(), "a game key only types")
	_key(KEY_ESCAPE)
	await process_frame
	_check(list.search_box().text == "" and list.is_open(), "Esc empties the box")
	_check(list.name_buttons().size() == count, "everyone back")
	list.search_box().grab_focus()
	_key(KEY_ESCAPE)
	await process_frame
	_check(not list.is_open(), "Esc on an empty box closes")

	list.open()
	list.search_box().text = "zzzz"
	list.search_box().text_changed.emit("zzzz")
	_check(list.name_buttons().is_empty(), "nobody matches")
	list.close()
	list.open()
	_check(list.name_buttons().size() == count and list.search_box().text == "", "filters reset")

	var gone: Worker = system.workers.pop_back()
	list.refresh()
	_check(list.name_buttons().size() == count - 1, "a settler who left loses their row")
	system.workers.append(gone)


func _key(code: Key, typed: String = "") -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = typed.unicode_at(0) if typed != "" else 0
		event.pressed = pressed
		root.push_input(event)
