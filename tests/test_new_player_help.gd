extends SceneTree
## Help for new players: the First steps rules, what is remembered, the problem report zip, and
## in the real Main scene the Help page, the scrolls and the pause when the window loses focus.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_new_player_help.gd

const SETTINGS := "user://test_guide_settings.cfg"
const FOLDER := "user://test_reports"
const GUIDE: GuideDef = preload("res://data/guide.tres")

var _failures: int = 0


func _initialize() -> void:
	_cleanup()
	_test_data()
	_test_report_texts()
	await _test_first_steps()
	await _test_who_sees_what()
	await _test_menu_and_report()
	await _test_focus_pause()
	_cleanup()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _make_main() -> Node:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	return main


func _drop(main: Node) -> void:
	main.queue_free()
	await process_frame


func _test_data() -> void:
	_check(GUIDE.news_version == GameVersion.number(), "What is new is written for the project's version")
	_check(GUIDE.steps.size() == 4, "there are four First steps")
	var catalog: BuildingCatalog = load("res://data/building_catalog.tres")
	var ids: Array[StringName] = []
	for type in catalog.buildings:
		ids.append(type.id)
	var unknown: Array[StringName] = []
	for step in GUIDE.steps:
		for id in step.building_ids:
			if id not in ids:
				unknown.append(id)
	_check(unknown.is_empty(), "every building a step names exists %s" % str(unknown))
	_check(not NewPlayerHelp.tips().is_empty(), "the Help page has key tips")


func _test_report_texts() -> void:
	var windows := ProblemReport.without_user_names("at C:\\Users\\Anna Nowak\\AppData\\x.log and C:/Users/anna/y")
	_check(not "nna" in windows and "AppData" in windows, "Windows user names are blanked: %s" % windows)
	var linux := ProblemReport.without_user_names("open /home/anna/.local/share")
	_check(linux == "open /home/<name>/.local/share", "Linux user names are blanked: %s" % linux)


func _test_first_steps() -> void:
	var main := await _make_main()
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	_check(FirstSteps.done_count(GUIDE, state, system) == 0, "a new village has taken no step")
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var spot: Vector2i = state.find_building_spot(house, Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0)))
	state.add_building(house, spot)
	_check(FirstSteps.is_done(GUIDE.steps[1], state, system), "a finished house is a step")
	var hut: BuildingDef = load("res://data/buildings/forager_hut.tres")
	var placed := state.add_building(hut, state.find_building_spot(hut, spot))
	for worker in system.workers:
		worker.workplace = null
	_check(not FirstSteps.is_done(GUIDE.steps[2], state, system), "an empty forager hut is not yet food")
	system.workers[0].workplace = placed
	_check(FirstSteps.is_done(GUIDE.steps[2], state, system), "with a settler working there it is")
	main.help.show_first_steps()
	_check(main.help.first_steps_scroll.is_open() and main.is_scroll_open(), "the First steps scroll unrolls")
	_check(main.help.first_steps_scroll.marks() == ["To do", "Done", "Done", "To do"],
			"it ticks what is done: %s" % str(main.help.first_steps_scroll.marks()))
	main.help.first_steps_scroll.close()
	await _drop(main)


func _test_who_sees_what() -> void:
	var main := await _make_main()
	var help: NewPlayerHelp = main.help
	_check(not help.first_steps_scroll.is_open() and not help.button.visible, "a Main in a test shows nothing by itself")
	help.enable(false, SETTINGS)
	_check(help.first_steps_scroll.is_open() and not help.guide_scroll.is_open(), "a new player gets the First steps")
	_check(help.button.visible and help.button.text == "First steps 0 of 4", "and the reminder: %s" % help.button.text)
	help.first_steps_scroll.hide_button().pressed.emit()
	_check(not help.first_steps_scroll.is_open() and not help.button.visible, "it can be turned off")
	await _drop(main)

	main = await _make_main()
	main.help.enable(false, SETTINGS)
	_check(not main.is_scroll_open() and not main.help.button.visible, "the next start shows nothing")
	await _drop(main)

	DirAccess.remove_absolute(SETTINGS)
	main = await _make_main()
	main.help.enable(true, SETTINGS)
	_check(main.help.guide_scroll.is_open() and not main.help.first_steps_scroll.is_open(),
			"somebody with saves gets What is new instead")
	_check(not main.help.button.visible, "and no reminder")
	await _drop(main)

	var file := ConfigFile.new()
	file.load(SETTINGS)
	file.set_value("guide", "seen_version", "0.0")
	file.set_value("guide", "first_steps_closed", false)
	file.save(SETTINGS)
	main = await _make_main()
	main.help.enable(false, SETTINGS)
	_check(main.help.guide_scroll.is_open(), "after an update What is new shows even without saves")
	await _drop(main)


func _test_menu_and_report() -> void:
	var main := await _make_main()
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	var opened: Array[String] = []
	menu.open_folder = func(path: String) -> Error:
		opened.append(path)
		return OK
	main.open_menu()
	menu.show_help()
	_check(menu.mode() == PauseMenu.Mode.HELP, "the Esc menu has a Help page")
	menu.guide_requested.emit(&"credits")
	_check(not menu.is_open() and main.help.guide_scroll.is_open(), "Credits closes the menu and unrolls")
	main.help.guide_scroll.close()
	main.open_menu()
	menu.show_report()
	# A stand-in autosave under its own name, so the player's saves are left alone.
	var def := AutosaveDef.new()
	def.slot_prefix = "test_report_auto"
	main.help.autosave_defs = [def] as Array[AutosaveDef]
	var autosave := SaveSlots.slot_path(Autosave.slot_name(def, 1))
	DirAccess.make_dir_recursive_absolute(SaveSlots.DIR)
	FileAccess.open(autosave, FileAccess.WRITE).store_string("{}")
	var before := SaveSlots.list().size()
	var zip_path: String = main.saves.report_problem("The well is on fire", FOLDER)
	_check(FileAccess.file_exists(zip_path), "the report zip is made: %s" % zip_path)
	_check(SaveSlots.list().size() == before, "no save slot is added")
	_check(opened.size() == 1, "its folder is opened")
	var zip := ZIPReader.new()
	zip.open(zip_path)
	var files := zip.get_files()
	_check("note.txt" in files and "village.json" in files, "it holds the note and the village: %s" % str(files))
	var note := zip.read_file("note.txt").get_string_from_utf8()
	_check("The well is on fire" in note and GameVersion.label() in note, "the note says what happened and the version")
	_check("Map seed: " in note and "Village played: " in note, "and the seed and play time")
	var village: Variant = JSON.parse_string(zip.read_file("village.json").get_string_from_utf8())
	_check(village is Dictionary and village.has("version"), "the village is a save")
	_check("last_autosave.json" in files, "it holds the last autosave")
	zip.close()
	DirAccess.remove_absolute(autosave)
	_check(not FileAccess.file_exists(FOLDER + "/village.tmp"), "the temporary save is removed")
	await _drop(main)


func _test_focus_pause() -> void:
	var main := await _make_main()
	var hours: float = main.game_state.clock.total_hours
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	for i in 5:
		await process_frame
	_check(is_equal_approx(main.game_state.clock.total_hours, hours), "the game stands still in another window")
	main.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	# The clock moves a whole simulation slice at a time, so give it a few real frames.
	var deadline := Time.get_ticks_msec() + 2000
	while is_equal_approx(main.game_state.clock.total_hours, hours) and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(main.game_state.clock.total_hours > hours, "and goes on when the player is back")
	await _drop(main)


func _cleanup() -> void:
	DirAccess.remove_absolute(SETTINGS)
	if not DirAccess.dir_exists_absolute(FOLDER):
		return
	for file_name in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + file_name)
	DirAccess.remove_absolute(FOLDER)
