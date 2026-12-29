extends SceneTree
## The "UI size" slider: it starts at the default, scales the window and is remembered.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_ui_size.gd

const PATH := "user://test_ui_size.cfg"

var _failures: int = 0


func _initialize() -> void:
	DirAccess.remove_absolute(PATH)
	var first := UiSizeSlider.new(PATH)
	root.add_child(first)
	await process_frame
	_check(is_equal_approx(root.content_scale_factor, ViewSettings.DEFAULT_UI_SIZE), "starts at the default size")
	first.slider.value = 80.0
	_check(is_equal_approx(root.content_scale_factor, 0.8), "moving it scales the UI")
	first.free()
	var second := UiSizeSlider.new(PATH)
	_check(is_equal_approx(second.slider.value, 80.0), "the size is remembered")
	second.free()
	var broken := ConfigFile.new()
	broken.set_value(ViewSettings.SECTION, ViewSettings.KEY_UI_SIZE, 40.0)
	broken.save(PATH)
	var settings := ViewSettings.new(PATH)
	settings.load_or_default()
	_check(is_equal_approx(settings.ui_size, ViewSettings.MAX_UI_SIZE), "a wrong number in the file is kept in range")
	DirAccess.remove_absolute(PATH)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
