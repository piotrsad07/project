extends SceneTree
## The "Set work area" tool in the real scene: the Building panel request and the G key, dragging a rectangle with
## a green (allowed) or red (too far) preview, applying it, cancelling, mode switching, and the
## selection showing the chosen rectangle instead of the circle. No window or real mouse needed:
## the tool's cell-level methods stand in for the mouse.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_work_area_tool.gd

var _failures: int = 0


func _initialize() -> void:
	_test_input_actions()
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var tool: WorkAreaTool = main.get("work_area_tool")
	var selector: BuildingSelector = main.get("building_selector")
	var panel: BuildPanel = main.get_node("UI/BuildPanel")
	var building_panel: BuildingPanel = main.get_node("UI/BuildingPanel")
	var spot := TestHelpers.find_grass_area(state.map, 8, 4)
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot)
	var house := state.add_building(load("res://data/buildings/house.tres"), spot + Vector2i(0, 6))
	await process_frame
	_check(building_panel.shown_building() == null, "the Building panel shows nothing with nothing selected")

	selector.select_cell(house.grid_position)
	building_panel.work_area_requested.emit()
	_check(not tool.is_active(), "the tool does not start for a house (no work radius)")

	selector.select_cell(cutter.grid_position)
	_check(building_panel.shown_building() == cutter, "the Building panel shows the selected woodcutter")
	var circle_tiles := selector.radius_view().shown_tile_count()
	_check(circle_tiles > 0, "the selection shows the default circle")

	building_panel.work_area_requested.emit()
	_check(tool.is_active() and main.call("_is_mouse_tool_active"), "the panel request starts the tool, and other clicks step aside")

	# A valid drag: green, then applied on release.
	var rect := Rect2i(spot.x + 4, spot.y, 3, 3)
	tool.begin_drag(Vector2i(rect.position))
	tool.update_drag(rect.end - Vector2i.ONE)
	_check(tool.is_dragging() and tool.drag_rect() == rect, "dragging from one corner to the other makes that rectangle")
	_check(tool.preview_is_valid(), "a rectangle near the building is valid")
	_check(tool.preview_view().visible and tool.preview_view().shown_tile_count() == 9, "the preview shows its 9 tiles")
	_check(tool.preview_view().tint().g > tool.preview_view().tint().r, "the preview is green")
	tool.finish_drag()
	_check(cutter.has_custom_work_area and cutter.work_area == rect, "letting go sets the work area")
	_check(not tool.is_active(), "the tool ends after a successful drag")
	_check(not tool.preview_view().visible, "the preview is hidden again")
	_check(selector.radius_view().shown_tile_count() == 9, "the selection now shows the chosen rectangle instead of the circle")

	# Dragging backwards (bottom-right to top-left) gives the same kind of rectangle.
	building_panel.work_area_requested.emit()
	var elsewhere := Rect2i(rect.position + Vector2i(0, 6), rect.size)
	tool.begin_drag(elsewhere.end - Vector2i.ONE)
	tool.update_drag(elsewhere.position)
	_check(tool.drag_rect() == elsewhere, "dragging backwards gives the same rectangle")
	tool.cancel()

	# Stretching: a press on a corner or edge moves only those sides.
	building_panel.work_area_requested.emit()
	_check(tool.preview_view().shown_tile_count() == 9, "the tool shows the present area")
	tool.begin_drag(rect.end - Vector2i.ONE)
	tool.finish_drag()
	_check(cutter.work_area == rect and tool.is_active(), "a click on the edge without dragging changes nothing")
	tool.begin_drag(rect.end - Vector2i.ONE)
	tool.update_drag(rect.end + Vector2i.ONE)
	_check(tool.drag_rect() == Rect2i(rect.position, Vector2i(5, 5)), "a corner drag moves two sides")
	tool.finish_drag()
	tool.start(cutter)
	var side := Vector2i(cutter.work_area.end.x - 1, cutter.work_area.position.y + 2)
	tool.begin_drag(side)
	tool.update_drag(side + Vector2i(-2, 3))
	_check(tool.drag_rect() == Rect2i(rect.position, Vector2i(3, 5)), "an edge drag moves one side only")
	tool.cancel()
	cutter.set_work_area(rect)

	# A too-far drag: red, refused, tool stays on.
	var messages: Array[String] = []
	tool.message.connect(func(text: String) -> void: messages.append(text))
	building_panel.work_area_requested.emit()
	var far := cutter.footprint_centre() + Vector2(cutter.type.max_work_distance + 5, 0)
	tool.begin_drag(Vector2i(far))
	tool.update_drag(Vector2i(far) + Vector2i(2, 2))
	_check(not tool.preview_is_valid(), "a rectangle too far away is not valid")
	_check(tool.preview_view().tint().r > tool.preview_view().tint().g, "the preview is red")
	tool.finish_drag()
	_check(cutter.work_area == rect, "a too-far rectangle changes nothing")
	_check(tool.is_active() and not tool.is_dragging(), "the tool stays on after a refused drag so the player can try again")
	_check(messages.size() == 1 and messages[0].contains("Too far"), "a refused drag says why")

	# Cancel with the actions (Esc / right click) and with G.
	var cancel := InputEventAction.new()
	cancel.action = "work_area_cancel"
	cancel.pressed = true
	tool._unhandled_input(cancel)
	_check(not tool.is_active(), "work_area_cancel leaves the tool")
	_check(selector.selected() == cutter, "cancelling keeps the building selected")
	var key := InputEventAction.new()
	key.action = "set_work_area"
	key.pressed = true
	main._unhandled_input(key)
	_check(tool.is_active(), "the set_work_area key starts the tool for the selected building")

	# Mode switching.
	panel.demolish_selected.emit()
	_check(not tool.is_active(), "starting demolish mode ends the tool")
	selector.select_cell(cutter.grid_position)
	building_panel.work_area_requested.emit()
	selector.deselect()
	_check(not tool.is_active() and building_panel.shown_building() == null, "deselecting ends the tool and hides the panel")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_input_actions() -> void:
	for action in ["set_work_area", "work_area_confirm", "work_area_cancel"]:
		_check(InputMap.has_action(action), "the Input Map has %s" % action)
	var g := InputEventKey.new()
	g.physical_keycode = KEY_G
	g.pressed = true
	_check(g.is_action("set_work_area"), "G is set_work_area")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	_check(esc.is_action("work_area_cancel"), "Esc is work_area_cancel")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	_check(right.is_action("work_area_cancel"), "right-click is work_area_cancel")
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	_check(left.is_action("work_area_confirm"), "left-click is work_area_confirm")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
