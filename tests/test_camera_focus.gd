extends SceneTree
## Checks the camera glide: focus_on moves the rig to a point, clamps to the map,
## and manual panning cancels it.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_camera_focus.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var rig: CameraController = main.get_node("CameraRig")
	rig.set_map_bounds(Rect2(-50.0, -50.0, 100.0, 100.0))
	rig.position = Vector3(0.0, 0.0, 0.0)

	rig.focus_on(Vector3(10.0, 5.0, -20.0))
	_check(rig.is_focusing(), "focus_on starts gliding")
	rig._process(0.1)
	var after_one: float = rig.position.distance_to(Vector3(10.0, 0.0, -20.0))
	_check(after_one < 22.36 and after_one > 0.0, "moves toward the point")
	_check(is_equal_approx(rig.position.y, 0.0), "y stays the same")
	var frames: int = 0
	while rig.is_focusing() and frames < 1000:
		rig._process(0.016)
		frames += 1
	_check(not rig.is_focusing(), "glide ends")
	_check(rig.position.is_equal_approx(Vector3(10.0, 0.0, -20.0)), "ends exactly on the point")

	rig.focus_on(Vector3(500.0, 0.0, -500.0))
	frames = 0
	while rig.is_focusing() and frames < 1000:
		rig._process(0.016)
		frames += 1
	_check(rig.position.is_equal_approx(Vector3(50.0, 0.0, -50.0)), "point outside bounds is clamped")

	rig.focus_on(Vector3(0.0, 0.0, 0.0))
	Input.action_press("camera_pan_right")
	rig._process(0.016)
	Input.action_release("camera_pan_right")
	_check(not rig.is_focusing(), "WASD cancels the glide")

	rig.focus_on(Vector3(0.0, 0.0, 0.0))
	rig.cancel_focus()
	_check(not rig.is_focusing(), "cancel_focus stops")

	print("test_camera_focus: ", "PASS" if _failures == 0 else "%d FAILED" % _failures)
	quit(_failures)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", label)
