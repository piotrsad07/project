extends SceneTree
## Checks camera turns, the screen edge, camera spots (also through a save) and photo mode.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_camera_extras.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var rig: CameraController = main.get_node("CameraRig")
	rig.set_map_bounds(Rect2(-50.0, -50.0, 100.0, 100.0))
	_test_turning(rig)
	_test_edge(rig)
	_test_spots(main, rig)
	_test_photo_mode(main, rig)
	print("test_camera_extras: ", "PASS" if _failures == 0 else "%d FAILED" % _failures)
	quit(_failures)


func _test_turning(rig: CameraController) -> void:
	rig.position = Vector3.ZERO
	rig.turn(1)
	_settle(rig)
	_check(is_equal_approx(rig.rotation.y, PI / 2.0), "one turn left is a quarter")
	rig.pan(Vector2(0.0, -1.0), 0.1)
	_check(rig.position.x < -1.0 and absf(rig.position.z) < 0.01, "up on screen follows the turn")
	rig.turn(-2)
	_check(rig.quarter_turns() == 3, "turns wrap round")
	rig.turn(1)
	_settle(rig)
	_check(is_zero_approx(angle_difference(rig.rotation.y, 0.0)), "back to the start view")


func _test_edge(rig: CameraController) -> void:
	var size := Vector2(1440.0, 810.0)
	_check(CameraController.edge_direction(Vector2(700, 400), size, 8.0) == Vector2.ZERO, "middle: still")
	_check(CameraController.edge_direction(Vector2(2, 400), size, 8.0) == Vector2.LEFT, "left edge")
	_check(CameraController.edge_direction(Vector2(700, 809), size, 8.0) == Vector2.DOWN, "bottom edge")
	_check(is_equal_approx(CameraController.edge_direction(Vector2(1439, 1), size, 8.0).length(), 1.0), "corner is not faster")
	rig.position = Vector3.ZERO
	rig._process(0.1)
	_check(rig.position == Vector3.ZERO, "no movement while the mouse was never in the window")


func _test_spots(main: Node, rig: CameraController) -> void:
	var keys: CameraSpotKeys = main.get_node("CameraSpotKeys")
	var state: GameState = main.get("game_state")
	rig.position = Vector3(10.0, 0.0, -5.0)
	rig.turn(1)
	rig.zoom_by(6.0)
	var zoom := rig.zoom()
	_press(&"camera_spot_save_2")
	_check(state.camera_spots.has(2) and not state.camera_spots.has(1), "Ctrl+7 saves spot 2 only")
	rig.turn(1)
	rig.zoom_by(-10.0)
	rig.position = Vector3.ZERO
	_settle(rig)
	keys.go_to_spot(2)
	_settle(rig)
	_check(rig.position.is_equal_approx(Vector3(10.0, 0.0, -5.0)), "goes back to the place")
	_check(rig.quarter_turns() == 1 and is_equal_approx(rig.zoom(), zoom), "and the turn and zoom")
	var copy := CameraSpots.new()
	copy.read(JSON.parse_string(JSON.stringify(state.camera_spots.to_dictionary())))
	_check(copy.has(2) and copy.point(2) == Vector2(10.0, -5.0) and copy.turns(2) == 1, "survives the save text")
	copy.read({})
	_check(not copy.has(2), "an older save has no spots")
	main.call("save_to_slot", "camera extras test", "camera extras test")
	var ctx: SaveContext = main.call("_make_save_context")
	var session := SaveLoadService.load_slot(ctx, "camera extras test")
	_check(session != null and session.state.camera_spots.has(2), "spots are in the save file")
	SaveSlots.delete("camera extras test")


func _test_photo_mode(main: Node, rig: CameraController) -> void:
	var camera: Camera3D = rig.get_node("Camera3D")
	var ui: CanvasLayer = main.get_node("UI")
	var photo: PhotoMode = main.get("photo_mode")
	_press(&"photo_mode")
	_check(photo.is_active() and not ui.visible, "0 hides the interface")
	_check(camera.cull_mask & PhotoMode.OVERLAY_LAYER == 0, "and the marks in the world")
	_press(&"toggle_jobs")
	_check(not (main.get_node("UI/JobsPanel") as Control).visible, "other keys do nothing")
	_press(&"camera_turn_left")
	_check(rig.quarter_turns() == 2, "the camera still turns")
	_press(&"pause_menu")
	_check(not photo.is_active() and ui.visible, "Esc brings it back")
	_check(not main.call("is_menu_open"), "without opening the menu")
	_check(camera.cull_mask & PhotoMode.OVERLAY_LAYER != 0, "marks are back")
	_press(&"photo_mode")
	main.call("open_menu")
	_check(not photo.is_active() and ui.visible, "the menu ends photo mode")


func _press(action: StringName) -> void:
	var event := InputMap.action_get_events(action)[0].duplicate() as InputEventKey
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()


func _settle(rig: CameraController) -> void:
	for i in 200:
		rig._process(0.05)


func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", label)
