extends SceneTree
## The Settings page: fullscreen and volume are remembered, the sliders set the audio buses,
## and Esc goes from the page back to the menu.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_settings.gd

const PATH := "user://test_settings.cfg"

var _failures: int = 0


func _initialize() -> void:
	DirAccess.remove_absolute(PATH)
	var settings := ViewSettings.new(PATH)
	settings.load_or_default()
	_check(settings.fullscreen, "fullscreen is the default")
	var music := VolumeSlider.new(&"Music", "Music", PATH)
	root.add_child(music)   # a slider outside the tree sends no signal
	await process_frame
	var bus := AudioServer.get_bus_index(&"Music")
	_check(bus > 0 and AudioServer.get_bus_index(&"Sounds") > 0, "the Music and Sounds buses exist")
	music.slider.value = 50.0
	_check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.5), "the slider sets its bus")
	music.slider.value = 0.0
	_check(AudioServer.is_bus_mute(bus), "zero is silent")
	music.free()
	var box := FullscreenSwitch.new(PATH)
	root.add_child(box)
	box.button_pressed = false
	box.free()
	settings.load_or_default()
	_check(not settings.fullscreen and is_zero_approx(settings.volumes[&"Music"]), "both are remembered")

	var menu: PauseMenu = load("res://ui/PauseMenu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	menu.open()
	menu.show_settings()
	_check(menu.mode() == PauseMenu.Mode.SETTINGS, "the Settings page opens")
	var esc := InputEventAction.new()
	esc.action = &"pause_menu"
	esc.pressed = true
	Input.parse_input_event(esc)
	await process_frame
	await process_frame
	_check(menu.is_open() and menu.mode() == PauseMenu.Mode.MAIN, "Esc goes back to the menu")
	menu.free()

	DirAccess.remove_absolute(PATH)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
