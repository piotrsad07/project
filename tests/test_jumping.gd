extends SceneTree
## Checks following a settler with the camera and jumping from a name, a chronicle line or a
## news message.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_jumping.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var rig: CameraController = main.get_node("CameraRig")
	var panel: SettlerPanel = main.get_node("UI/SettlerPanel")
	var label: MessageLabel = main.get_node("UI/MessageLabel")
	var chronicle: ChroniclePanel = main.get_node("UI/ChroniclePanel")
	var first: Worker = main.worker_system.workers[0]
	var second: Worker = main.worker_system.workers[1]
	main.game_state.execute(TogglePauseCommand.new())

	main.toggle_follow()
	_check(not rig.is_following(), "nothing selected, nothing to follow")
	main.worker_selector.select(first)
	main.toggle_follow()
	_check(rig.is_following(), "follows the selected settler")
	_settle(rig)
	_check(_at(rig, main, first), "camera reaches them")
	first.walker.position += Vector2(5.0, 3.0)
	_settle(rig)
	_check(_at(rig, main, first), "camera stays with them as they move")
	rig.zoom_by(2.0)
	_check(rig.is_following(), "zoom keeps following")
	main.worker_selector.select(second)
	_settle(rig)
	_check(rig.is_following() and _at(rig, main, second), "another pick is followed instead")
	Input.action_press("camera_pan_right")
	rig._process(0.016)
	Input.action_release("camera_pan_right")
	_check(not rig.is_following(), "panning stops following")
	main.toggle_follow()
	main.worker_selector.deselect()
	_check(not rig.is_following(), "deselecting stops following")

	main.social.add_affinity(first, second, 1000.0)
	main.worker_selector.select(first)
	panel.refresh()
	_check(panel.friend_link() != null and panel.friend_link().text == second.display_name, "friend name is a link")
	_check(panel.rival_link() == null, "no rival link")
	panel.friend_link().pressed.emit()
	_check(main.worker_selector.selected() == second and panel.shown_worker() == second, "click selects the friend")
	_settle(rig)
	_check(_at(rig, main, second), "and goes there")
	_check(main.jump_to_settler(first.settler_id), "jump by id")
	_check(not main.jump_to_settler(99999), "unknown id")

	main.worker_selector.deselect()
	var about: Array[Worker] = [second]
	main.game_state.chronicle.add(&"test", "Something about them.", about)
	chronicle.open()
	var line: Label = null
	for child in chronicle.content().get_children():
		if (child as Label).text == "Something about them.":
			line = child
	_check(line != null and line.theme_type_variation == &"ParchmentLinkLabel", "chronicle line is a link")
	var press := InputEventAction.new()
	press.action = &"select_building"
	press.pressed = true
	line.gui_input.emit(press)
	_check(not chronicle.is_open() and main.worker_selector.selected() == second, "chronicle click jumps")

	main.worker_selector.deselect()
	main.worker_system.life.news.emit("A stray cat has moved in", null)
	_check(not label.is_clickable(), "news about nobody is plain")
	main.worker_system.life.news.emit("A wish", first)
	_check(label.is_clickable() and label.mouse_filter == Control.MOUSE_FILTER_STOP, "news about a settler is clickable")
	_check(label.click() and main.worker_selector.selected() == first, "clicking jumps to them")
	_check(not label.is_clickable() and label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "used up")

	print("PASS" if _failures == 0 else "%d FAILED" % _failures)
	quit(_failures)


func _settle(rig: CameraController) -> void:
	for i in 300:
		rig._process(0.05)


func _at(rig: CameraController, main: Node, worker: Worker) -> bool:
	var want: Vector3 = main._worker_world_position(worker)
	return Vector2(rig.position.x - want.x, rig.position.z - want.z).length() < 0.2


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAILED: " + what)
