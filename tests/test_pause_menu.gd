extends SceneTree
## The Esc menu in the real Main scene: Esc opens it only when no tool or selection wants the
## key, the game stands still while it is open, Esc closes it, saving and loading go through the
## list, and quick save/load use the "quicksave" slot. Test files are called "test_menu_*".
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_pause_menu.gd

const PREFIX := "test_menu_"
## The player's own quicksave waits under this name while the test uses the slot.
const KEPT_QUICKSAVE := "user://saves/quicksave.json.kept_by_test"

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")


func _initialize() -> void:
	_cleanup()
	_set_quicksave_aside()
	await _test_esc_rules()
	await _test_save_list_and_load()
	await _test_save_on_quit()
	_cleanup()
	_put_quicksave_back()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _make_main() -> Node:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main   # so reload_current_scene works like in the game
	await process_frame
	return main


func _press_esc() -> void:
	# A real Esc key press, so every action bound to Esc fires, as in the game.
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_ESCAPE
		event.keycode = KEY_ESCAPE
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await process_frame


func _test_esc_rules() -> void:
	var main := await _make_main()
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	_check(not menu.is_open(), "the menu starts closed")
	await _press_esc()
	_check(menu.is_open(), "Esc opens the menu when nothing else wants it")
	var copied: Array[String] = []
	menu.copy_text = func(text: String) -> void: copied.append(text)
	menu.copy_seed()
	_check(copied.size() == 1 and copied[0] == str(main.get_node("MapView").settings.map_seed), "the seed button copies the seed")
	var hours: float = main.game_state.clock.total_hours
	for i in 5:
		await process_frame
	_check(is_equal_approx(main.game_state.clock.total_hours, hours), "the game stands still while the menu is open")
	await _press_esc()
	_check(not menu.is_open(), "Esc closes it again")
	# A tool in use keeps Esc for itself.
	main._placer.start_placing(_house)
	await _press_esc()
	_check(not menu.is_open() and not main._placer.is_placing(), "Esc while placing a building only cancels the placing")
	await _press_esc()
	_check(menu.is_open(), "the next Esc opens the menu")
	menu.close()
	var build: BuildPanel = main.get_node("UI/BuildPanel")
	build.visible = true
	await _press_esc()
	_check(not build.visible and not menu.is_open(), "Esc closes the Build menu before the pause menu")
	await _press_esc()
	_check(menu.is_open(), "with the Build menu closed, Esc opens the pause menu")
	menu.close()
	main.queue_free()
	await process_frame


func _test_save_on_quit() -> void:
	var main := await _make_main()
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	var def := AutosaveDef.new()
	def.slot_prefix = PREFIX + "quit"
	main.quit_save_def = def
	var quits: Array[bool] = []
	main.quit_game = func() -> void: quits.append(true)
	var slot := Autosave.slot_name(def, 1)
	menu.quit_requested.emit()
	_check(SaveSlots.exists(slot) and quits.size() == 1, "Save and quit writes a save, then quits")
	SaveSlots.delete(slot)
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(SaveSlots.exists(slot) and quits.size() == 2, "closing the window saves too")
	def.keep = 0   # makes the save fail
	main.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(quits.size() == 2 and menu.is_open(), "a failed save does not quit; the menu opens to ask")
	menu.close()
	main.queue_free()
	await process_frame


func _test_save_list_and_load() -> void:
	var main := await _make_main()
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	var slot := PREFIX + "a"
	menu.open()
	menu.show_slots(PauseMenu.Mode.SAVE)
	var before := menu.row_count()
	menu.request_save("  " + slot + "  ")
	_check(SaveSlots.exists(slot), "saving from the menu writes the file")
	menu.refresh_list()
	_check(menu.row_count() == before + 1, "the new file shows in the list")
	menu.request_save("")
	_check(menu.row_count() == before + 1, "an empty name saves nothing")
	main.game_state.clock.total_hours += 3.0
	var saved_hours: float = main.game_state.clock.total_hours
	main.game_state.clock.total_hours += 7.0
	_check(main.saves.save_to_slot(slot, "Menu test"), "saving again into the same slot works")
	var asked: ConfirmDialog = menu._confirm
	menu.request_load(slot)
	await process_frame
	_check(asked.visible and current_scene == main, "loading from the menu asks first")
	asked.get_cancel_button().pressed.emit()
	for i in 3:
		await process_frame
	_check(current_scene == main, "Cancel keeps the running village")
	var opened: Array[String] = []
	menu.open_folder = func(path: String) -> Error:
		opened.append(path)
		return OK
	menu.open_saves_folder()
	_check(opened == [ProjectSettings.globalize_path(SaveSlots.DIR)], "the folder button opens the saves folder")
	menu.close()
	# Quick keys use the quicksave slot.
	main.saves.quick_save()
	_check(SaveSlots.exists(SaveSlots.QUICK_NAME), "quick save writes the quicksave slot")
	main.saves.quick_load()
	await process_frame
	_check(main.confirm_dialog.visible and main.game_state.clock.paused and current_scene == main, "quick load asks first and pauses")
	main.confirm_dialog.dismiss()
	_check(not main.game_state.clock.paused, "saying no lets the game go on")
	# Loading a slot builds the game and reloads the scene.
	main.saves.load_from_slot(slot)
	for i in 4:
		await process_frame
	var loaded: Node = current_scene
	_check(loaded != null and loaded != main, "loading a slot reloads the scene")
	_check(loaded != null and absf(loaded.game_state.clock.total_hours - (saved_hours + 7.0)) < 0.1, "the new game has the saved clock (%.2f, a few frames have run)" % (saved_hours + 7.0))
	_check(loaded != null and not (loaded.get_node("UI/PauseMenu") as PauseMenu).is_open(), "the menu is closed after a load")
	if loaded != null:
		loaded.queue_free()
	await process_frame


## A file left aside by a run that crashed is the real one, so it is never written over.
func _set_quicksave_aside() -> void:
	var path := SaveSlots.slot_path(SaveSlots.QUICK_NAME)
	if FileAccess.file_exists(path) and not FileAccess.file_exists(KEPT_QUICKSAVE):
		DirAccess.rename_absolute(path, KEPT_QUICKSAVE)


func _put_quicksave_back() -> void:
	SaveSlots.delete(SaveSlots.QUICK_NAME)
	if FileAccess.file_exists(KEPT_QUICKSAVE):
		DirAccess.rename_absolute(KEPT_QUICKSAVE, SaveSlots.slot_path(SaveSlots.QUICK_NAME))


func _cleanup() -> void:
	for entry in SaveSlots.list():
		if String(entry["slot"]).begins_with(PREFIX):
			SaveSlots.delete(entry["slot"])
