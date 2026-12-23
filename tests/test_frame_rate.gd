extends SceneTree
## The "Show frame rate" box in the Esc menu: it is remembered, and its counter shows the frame
## rate and the slowest frame, also while the menu is closed.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_frame_rate.gd

const PATH := "user://test_frame_rate.cfg"

var _failures: int = 0


func _initialize() -> void:
	DirAccess.remove_absolute(PATH)
	var box := FrameRateSwitch.new(PATH)
	root.add_child(box)
	_check(not box.button_pressed and not box.counter.visible, "off until ticked")
	box.button_pressed = true
	_check(box.counter.visible, "ticking shows the counter")
	box.visible = false
	_check(box.counter.visible, "the counter stays with the box hidden")
	for i in 59:
		box.counter.add_frame(0.016)
	box.counter.add_frame(0.2)
	_check(box.counter.text() == "52 frames per second, slowest 200 ms", "it reads '%s'" % box.counter.text())
	var again := FrameRateSwitch.new(PATH)
	_check(again.button_pressed and again.counter.visible, "the choice is remembered")
	var names := ViewSettings.new(PATH)
	names.load_or_default()
	names.set_show_all_names(true)
	names.load_or_default()
	_check(names.show_frame_rate, "saving another setting keeps it")
	again.free()
	DirAccess.remove_absolute(PATH)

	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var found := main.find_children("FrameRate", "CheckBox", true, false)
	_check(found.size() == 1, "the box is in the Esc menu")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
