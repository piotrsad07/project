extends SceneTree
## The crash marker: left while the game runs, gone after a proper close, and the offer of a
## problem report when it was left behind.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_crash_marker.gd

const PATH := "user://test_running.marker"

var _failures: int = 0


func _initialize() -> void:
	DirAccess.remove_absolute(PATH)
	_test_marker()
	await _test_offer()
	DirAccess.remove_absolute(PATH)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _test_marker() -> void:
	var marker := CrashMarker.new()
	_check(not marker.start(PATH), "a first start finds no marker")
	_check(FileAccess.file_exists(PATH), "the marker is there while running")
	_check(CrashMarker.new().start(PATH), "a marker left behind is noticed")
	marker.stop()
	_check(not FileAccess.file_exists(PATH), "a proper close removes it")


func _test_offer() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	FileAccess.open(PATH, FileAccess.WRITE).close()
	main.watch_for_crash(PATH)
	_check(main.confirm_dialog.visible, "the player is asked")
	main.confirm_dialog.confirmed.emit()
	_check(main.is_menu_open(), "OK opens the report page")
	main.free()
	_check(not FileAccess.file_exists(PATH), "leaving the game removes the marker")
