extends SceneTree
## Stage 13 controls in Main: the right-click menu's actions, the camera's back key, the names
## shown while Alt is held, double-click to follow, Delete for demolish mode and middle-click copy.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_quick_controls.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var rig: CameraController = main.get_node("CameraRig")
	var spot := TestHelpers.find_grass_area(state.map, 10, 6)
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot)

	var menu: BuildingMenu = main.get_node("BuildingMenu")
	_check(menu.open_at(spot), "a right-click on a building fills the menu")
	_check(main.building_selector.selected() == cutter, "and selects it")
	var pause := _item(menu, "Pause work")
	_check(pause >= 0 and _item(menu, "Demolish") >= 0, "the menu has the panel's actions")
	menu.choose(pause)
	_check(cutter.work_paused, "choosing an item does what the button does")
	_check(not menu.open_at(spot + Vector2i(8, 5)), "empty ground has no menu")
	main.building_selector.deselect()
	menu.choose(pause)
	_check(cutter.work_paused, "a menu left open for an unselected building does nothing")

	rig.cancel_focus()
	var start := rig.position
	rig.focus_on(start + Vector3(6, 0, 0))
	rig.position = start + Vector3(6, 0, 0)
	rig.cancel_focus()
	rig.focus_on(start + Vector3(6, 0, 6))
	rig.position = start + Vector3(6, 0, 6)
	rig.cancel_focus()
	_check(rig.go_back(), "back after two jumps")
	rig.position = start + Vector3(6, 0, 0)
	_check(rig.go_back(), "and back again")
	rig.position = start
	_check(not rig.go_back(), "then there is nowhere left")
	for step in 15:
		rig.cancel_focus()
		rig.position = start
		rig.focus_on(start + Vector3(5, 0, 0))
	var steps := 0
	while rig.go_back():
		steps += 1
	_check(steps == rig.back_steps, "only %d places are kept (%d)" % [rig.back_steps, steps])

	var names: BuildingNamesView = main.get_node("BuildingNames")
	names.set_shown(true)
	_check(names.get_child_count() == state.buildings.filter(func(b: PlacedBuilding) -> bool:
		return not b.type.is_pile).size(), "one name per building, none for piles")
	_check((names.get_child(names.get_child_count() - 1) as Label3D).text == cutter.display_name, "it is the building's name")
	names.set_shown(false)
	_check(names.get_child_count() == 0, "and they go when the key is let go")

	var worker: Worker = main.worker_system.spawn_worker_at(load("res://data/units/worker.tres"), spot + Vector2i(6, 4))
	main.worker_selector.double_clicked.emit(worker)
	_check(rig.is_following(), "a double-click follows the settler")
	rig.cancel_focus()

	var delete := InputEventAction.new()
	delete.action = &"demolish_selected"
	delete.pressed = true
	var demolish: DemolishTool = main.get_node("DemolishTool")
	main.worker_selector.deselect()
	main._unhandled_input(delete)
	_check(demolish.is_active(), "Delete with nothing selected starts demolish mode")
	main._unhandled_input(delete)
	_check(not demolish.is_active(), "and Delete again leaves it")

	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	_check(placer.pick_at(spot) and placer.is_placing(), "a pick starts placing a copy")
	# The same with real mouse events, through every input handler.
	placer.cancel()
	main.building_selector.deselect()
	var map_view: MapView = main.get_node("MapView")
	var centre := map_view.footprint_center(cutter.grid_position, cutter.size())
	rig.cancel_focus()
	rig.position = Vector3(centre.x, rig.position.y, centre.z)
	await process_frame
	var at: Vector2 = (rig.get_node("Camera3D") as Camera3D).unproject_position(centre)
	_click(at, MOUSE_BUTTON_MIDDLE)
	_check(placer.is_placing(), "a middle click on a building starts a copy")
	placer.cancel()
	_click(at, MOUSE_BUTTON_MIDDLE, Vector2(60, 0))
	_check(not placer.is_placing(), "a middle drag does not")
	main.worker_selector.select(worker)
	_click(at, MOUSE_BUTTON_RIGHT)
	_check(menu.popup.visible and main.building_selector.selected() == cutter,
			"a right-click opens the menu even with a settler selected")
	menu.popup.hide()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _click(at: Vector2, button: MouseButton, moved: Vector2 = Vector2.ZERO) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		event.position = at if pressed else at + moved
		event.global_position = event.position
		root.push_input(event, true)


func _item(menu: BuildingMenu, text: String) -> int:
	for index in menu.popup.item_count:
		if menu.popup.get_item_text(index) == text:
			return index
	return -1


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
