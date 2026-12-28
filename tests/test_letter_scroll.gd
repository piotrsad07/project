extends SceneTree
## A letter in the real Main scene: it unrolls and pauses the game, can't be closed or replaced
## without answering, the Esc menu opens over it, a save keeps the player's own pause, and an
## answer gives the old speed back.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_letter_scroll.gd

const SLOT := "test_letter_slot"

var _failures: int = 0
var _main: Node
var _clock: GameClock


func _initialize() -> void:
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.set_process(false)
	var state: GameState = _main.game_state
	_clock = state.clock
	state.execute(SetGameSpeedCommand.new(3))
	_clock.total_hours = 2.0 * _clock.def.hours_per_day + 10.0
	_main.popups.show_due_letter()
	var scroll: LetterScroll = _main.letter_scroll
	_check(scroll.is_open() and _clock.paused, "the letter unrolls and pauses the game")
	_check(not scroll.seal_button().visible and not scroll.roll_up_button().visible, "it has no close buttons")
	_check(scroll.choice_buttons().size() >= 2, "it shows its answers")
	_action(&"scroll_close")
	_check(scroll.is_open(), "Esc does not throw it away")
	_main._jobs_panel.open()
	_check(scroll.is_open() and not _main._jobs_panel.is_open(), "another scroll can't replace it")
	_main.hud._on_banner_pressed(&"build")
	_check(scroll.is_open() and not _main._build_panel.visible, "banners do nothing")
	_action(&"pause_menu")
	_check(_main.is_menu_open(), "Esc opens the menu")
	_check(scroll.get_index() < _main._pause_menu.get_index(), "the menu is drawn over the letter")
	_check(_main.saves.save_to_slot(SLOT, "Letter test"), "the game can be saved")
	_check(_clock.paused, "the game is still paused after saving")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSlots.slot_path(SLOT)))
	_check(data["clock"]["paused"] == false and int(data["clock"]["speed"]) == 3, "the save keeps the player's own pause and speed")
	_check(data["letters"]["waiting"] == String(state.letters.waiting_id), "the save keeps the waiting letter")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveSlots.slot_path(SLOT)))
	_main.close_menu()
	_check(not _main.get_node("CameraRig").is_processing(), "the camera still stands after the menu closes")
	var free_choice: Button = scroll.choice_buttons().back()
	free_choice.pressed.emit()
	_check(not scroll.is_open() and state.letters.waiting() == null, "answering rolls the letter up")
	_check(not _clock.paused and _clock.speed == 3, "the old speed comes back")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_main._input(event)
	_main._unhandled_input(event)
