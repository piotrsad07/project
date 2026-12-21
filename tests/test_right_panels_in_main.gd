extends SceneTree
## The right-side panels and the Village needs note inside Main: selecting a finished building
## opens the Building panel, a settler and a building replace each other, Esc / X / demolishing
## close it, its work-area button starts the tool, and the note shows problems and moves the camera.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_right_panels_in_main.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var spot := _find_grass_area(state.map, 10, 6)
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot)
	var worker: Worker = main.worker_system.spawn_worker_at(load("res://data/units/worker.tres"), spot + Vector2i(6, 4))
	var panel: BuildingPanel = main.get_node("UI/BuildingPanel")
	var settler_panel: SettlerPanel = main.get_node("UI/SettlerPanel")
	var note: VillageNeedsNote = main.get_node("UI/VillageNeedsNote")

	_check(not panel.visible, "the Building panel starts closed")
	main.building_selector.select_cell(cutter.grid_position)
	_check(panel.visible and panel.shown_building() == cutter, "selecting a building opens the Building panel")
	_check(not main._esc_is_free(), "Esc belongs to the selection while a building is selected")

	main.worker_selector.select(worker)
	_check(not panel.visible and settler_panel.visible, "selecting a settler closes the Building panel")
	main.building_selector.select_cell(cutter.grid_position)
	_check(panel.visible and not settler_panel.visible, "selecting a building closes the Settler panel")

	panel.work_area_requested.emit()
	_check(main.work_area_tool.is_active(), "the panel's work area button starts the work area tool")
	main.work_area_tool.cancel()

	(panel.find_child("Close", true, false) as Button).pressed.emit()
	_check(main.building_selector.selected() == null and not panel.visible, "the X button deselects and closes")

	main.building_selector.select_cell(cutter.grid_position)
	var cancel := InputEventAction.new()
	cancel.action = &"select_cancel"
	cancel.pressed = true
	main.building_selector._unhandled_input(cancel)
	_check(not panel.visible, "Esc closes the Building panel")

	main.building_selector.select_cell(cutter.grid_position)
	state.execute(DemolishBuildingCommand.new(cutter.grid_position))
	_check(not panel.visible, "demolishing the building closes the panel")

	main.simulate(1.0)
	_check(note.visible and note.line_count() > 0, "a homeless settler puts a line on the Village needs note")
	var line := VillageNeeds.Line.new()
	line.building = state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(0, 8))
	main._on_need_clicked(line)
	_check((main.get_node("CameraRig") as CameraController).is_focusing(), "clicking a line with a building moves the camera")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _find_grass_area(map: MapData, width: int, height: int) -> Vector2i:
	for y in range(8, map.height - height - 8):
		for x in range(8, map.width - width - 8):
			var clear := true
			for dy in height:
				for dx in width:
					if map.get_tile(x + dx, y + dy) != MapData.Tile.GRASS:
						clear = false
			if clear:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)
