extends SceneTree
## Tests the shared yes/no window on the game screen (ConfirmDialog, Main.confirm_dialog).
## Writes real files in user://saves, called "test_ask_*".
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_confirm_dialog.gd

const PREFIX := "test_ask_"

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var dialog: ConfirmDialog = main.confirm_dialog
	var clock: GameClock = main.game_state.clock
	var done: Array[bool] = []
	var action := func() -> void: done.append(clock.paused)

	dialog.ask("Sure?", action)
	_check(dialog.visible and clock.paused, "asking shows the window and pauses the game")
	var hours := clock.total_hours
	for i in 5:
		await process_frame
	_check(is_equal_approx(clock.total_hours, hours), "no game time passes while it is open")
	dialog.get_ok_button().pressed.emit()
	_check(done.size() == 1 and not done[0] and not clock.paused, "OK runs the action with the game running again")
	_check(not dialog.visible, "OK closes it")

	dialog.ask("Sure?", action)
	dialog.get_cancel_button().pressed.emit()
	await process_frame
	_check(done.size() == 1 and not dialog.visible and not clock.paused, "Cancel does nothing and the game goes on")

	main.game_state.execute(TogglePauseCommand.new())
	dialog.ask("Sure?", action)
	dialog.dismiss()
	_check(clock.paused, "a game the player paused stays paused")
	main.game_state.execute(TogglePauseCommand.new())

	var def := AutosaveDef.new()
	def.slot_prefix = PREFIX + "quit"
	main.quit_save_def = def
	main.quit_game = func() -> void: pass
	dialog.ask("Sure?", action)
	main.saves.save_and_quit()
	var slot := Autosave.slot_name(def, 1)
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SaveSlots.slot_path(slot)))
	_check(not dialog.visible and saved is Dictionary and not saved["clock"]["paused"], "quitting while asked saves a running game")
	SaveSlots.delete(slot)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
