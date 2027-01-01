extends SceneTree
## The title screen: Continue picks the newest save and hands it to Main, New game hands over
## the seed and start, and the Esc menu can go back to it.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_title_screen.gd

const SLOT := "zz_title_test"

var _failures: int = 0


func _initialize() -> void:
	var main: Main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.saves.save_to_slot(SLOT, "Title test")
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	var asked: Array = []
	menu.title_requested.connect(func() -> void: asked.append(true))
	_press(menu, "Save and quit to title")
	_check(asked.size() == 1, "the Esc menu offers the title screen")
	main.free()

	var title: TitleScreen = (load("res://scenes/Title.tscn") as PackedScene).instantiate()
	var entered: Array = []
	title.enter_game = func() -> void: entered.append(true)
	root.add_child(title)
	await process_frame
	_check(title.menu.is_open(), "the title menu shows")
	_check(_button(title.menu, "Resume") == null and _button(title.menu, "Save game") == null, "no in-game buttons")
	_press(title.menu, "Continue")
	_check(entered.size() == 1 and Main.pending_session != null, "Continue loads the newest save")
	Main.pending_session = null
	MapView.pending_map = null
	MapView.pending_settings = null

	title.menu.request_new_game("42")
	_check(entered.size() == 2 and MapView.pending_seed == 42 and Main.pending_start != null,
			"New game starts without asking")
	MapView.pending_seed = -1
	Main.pending_start = null

	title.load_village("zz_no_such_save")
	_check(entered.size() == 2, "a save that can't load stays on the title screen")
	SaveSlots.delete(SLOT)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## The first button whose text starts like `text`.
func _button(menu: PauseMenu, text: String) -> Button:
	for button: Button in menu.find_children("*", "Button", true, false):
		if button.text.begins_with(text):
			return button
	return null


func _press(menu: PauseMenu, text: String) -> void:
	var button := _button(menu, text)
	if button == null:
		_check(false, "there is a button: " + text)
		return
	button.pressed.emit()


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
