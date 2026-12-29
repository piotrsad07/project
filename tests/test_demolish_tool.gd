extends SceneTree
## Checks demolish mode in the real Main scene: the Demolish button, the red highlight,
## clicking, cancelling, the input actions and switching between modes. Needs no window.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_demolish_tool.gd

var _failures: int = 0
var _road: RoadDef = load("res://data/roads/dirt_road.tres")


func _initialize() -> void:
	_test_input_actions()
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	root.content_scale_factor = 1.0   # the clicks are aimed at 100% UI size
	main.set_process(false)
	var state: GameState = main.game_state
	var tool: DemolishTool = main.get_node("DemolishTool")
	var panel: BuildPanel = main.get_node("UI/BuildPanel")
	var buildings_view: BuildingsView = main.get_node("BuildingsView")
	var highlight: MeshInstance3D = tool.get_node("DemolishHighlight")
	var messages: Array[String] = []
	tool.demolished.connect(func(text: String) -> void: messages.append(text))
	_check(state.rules.refund_ratio == 0.5, "the game uses the rules file (refund 0.5)")

	var spot := TestHelpers.find_grass_area(state.map, 8, 4)
	var house := state.add_building(load("res://data/buildings/house.tres"), spot)
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(4, 0))
	state.add_road(_road, spot + Vector2i(0, 3))
	await process_frame
	_check(buildings_view.get_child_count() >= 2, "(setup) both buildings are drawn")
	var models_before := buildings_view.get_child_count()

	# The button.
	var button := panel.card_for(&"demolish")
	_check(button != null, "the build panel has a Demolish button")
	_check(not tool.is_active(), "demolish mode is off at the start")
	button.pressed.emit()
	_check(tool.is_active(), "pressing the button starts demolish mode")

	# Highlight.
	_check(not highlight.visible, "no highlight while the mouse is over nothing")
	tool.hover_cell(spot)
	_check(tool.hovered_building() == house and highlight.visible, "hovering a building highlights it")
	var material := (highlight.mesh as BoxMesh).material as StandardMaterial3D
	_check(material.albedo_color.r > 0.9 and material.albedo_color.g < 0.3 and material.albedo_color.a < 1.0, "the highlight is a see-through red")
	tool.hover_cell(spot + Vector2i(2, 2))   # empty grass
	_check(tool.hovered_building() == null and not highlight.visible, "hovering empty ground removes it")
	tool.hover_cell(spot + Vector2i(0, 3))
	_check(tool.is_road_hovered() and highlight.visible and tool.hovered_building() == null, "a road is highlighted")
	var roads_view: RoadsView = main.get_node("RoadsView")
	var tiles_before := roads_view.get_child_count()
	_press(tool, "demolish_confirm")
	_check(state.road_at(spot + Vector2i(0, 3)) == null and not highlight.visible, "clicking a road removes it")
	_check(roads_view.get_child_count() == tiles_before - 1, "its tile is gone from the view")
	_check(messages.size() == 1 and messages[0].contains("Removed"), "a message says so")
	messages.clear()
	state.add_road(_road, spot + Vector2i(1, 3))
	state.add_road(_road, spot + Vector2i(2, 3))
	tool.hover_cell(spot + Vector2i(1, 3))
	tool.drag_over_hovered()
	tool.hover_cell(spot + Vector2i(2, 3))
	tool.drag_over_hovered()
	_check(state.road_at(spot + Vector2i(1, 3)) == null and state.road_at(spot + Vector2i(2, 3)) == null, "dragging removes a line of road")
	tool.hover_cell(spot)
	tool.drag_over_hovered()
	_check(state.buildings.has(house), "dragging over a building leaves it")
	tool.hover_cell(spot + Vector2i(2, 2))
	messages.clear()

	# Clicking an empty tile does nothing too.
	var wood_before := state.stockpile.total(load("res://data/resources/wood.tres"))
	var buildings_before := state.buildings.size()
	_press(tool, "demolish_confirm")
	_check(state.buildings.size() == buildings_before and state.stockpile.total(load("res://data/resources/wood.tres")) == wood_before, "clicking with nothing hovered does nothing")

	# Demolish the house.
	tool.hover_cell(spot)
	var dialog: ConfirmDialog = main.confirm_dialog
	_press(tool, "demolish_confirm")
	_check(dialog.visible and dialog.dialog_text.contains("live"), "a lived-in house asks first: '%s'" % dialog.dialog_text)
	_check(state.buildings.has(house) and state.clock.paused, "nothing is removed and the game waits")
	dialog.get_cancel_button().pressed.emit()
	await process_frame
	_check(not dialog.visible and state.buildings.has(house) and not state.clock.paused, "Cancel changes nothing")
	_press(tool, "demolish_confirm")
	dialog.get_ok_button().pressed.emit()
	await process_frame
	_check(not state.buildings.has(house) and state.building_at(spot) != house, "clicking a highlighted building demolishes it")
	_check(state.stockpile.total(load("res://data/resources/wood.tres")) == wood_before + 15, "and refunds 15 of its 30 wood")
	_check(messages.size() == 1 and messages[0].contains("Demolished") and messages[0].contains("wood"), "a message says so: '%s'" % (messages[0] if not messages.is_empty() else ""))
	_check(buildings_view.get_child_count() == models_before, "its model is replaced in the view by the pile the refund fell into (no warehouse has room)")
	_check(tool.is_active() and not highlight.visible, "demolish mode stays on and the highlight is gone")

	# Cancel with the right mouse button / Esc.
	tool.hover_cell(cutter.grid_position)
	_press(tool, "demolish_cancel")
	_check(not tool.is_active() and not highlight.visible and state.buildings.has(cutter), "right-click / Esc leaves the mode without demolishing")
	_press(tool, "demolish_confirm")
	_check(state.buildings.has(cutter), "and clicks do nothing outside the mode")

	# Switching between modes.
	button.pressed.emit()
	var road_placer: RoadPlacer = main.get_node("RoadPlacer")
	var building_placer: BuildingPlacer = main.get_node("BuildingPlacer")
	panel.road_selected.emit(_road)
	_check(road_placer.is_placing() and not tool.is_active(), "choosing a road ends demolish mode")
	button.pressed.emit()
	_check(tool.is_active() and not road_placer.is_placing(), "pressing Demolish ends road mode")
	panel.building_selected.emit(load("res://data/buildings/house.tres"))
	_check(building_placer.is_placing() and not tool.is_active(), "choosing a building ends demolish mode")
	button.pressed.emit()
	_check(tool.is_active() and not building_placer.is_placing(), "pressing Demolish ends building mode")
	button.pressed.emit()
	_check(not tool.is_active(), "pressing Demolish again turns the mode off")

	# The Demolish tab toggles the mode with one real mouse click (no card click needed).
	root.size = Vector2i(1440, 810)
	panel.visible = true
	panel.select_tab(&"housing")
	await process_frame
	var tab := panel.tab_button(&"demolish")
	await _click(tab)
	_check(tool.is_active() and panel.current_tab() == &"demolish", "one click on the Demolish tab starts demolish mode")
	await _click(tab)
	_check(not tool.is_active(), "a second click on the (already open) Demolish tab turns it off")
	await _click(tab)
	_check(tool.is_active(), "and a third turns it on again")
	panel.select_tab(&"housing")
	_check(tool.is_active(), "opening a tab from code does not toggle demolish mode")

	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_input_actions() -> void:
	_check(InputMap.has_action("demolish_confirm") and InputMap.has_action("demolish_cancel"), "both demolish actions exist")
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	_check(left.is_action_pressed("demolish_confirm") and not left.is_action_pressed("demolish_cancel"), "left mouse button confirms")
	_check(right.is_action_pressed("demolish_cancel") and not right.is_action_pressed("demolish_confirm"), "right mouse button cancels")
	_check(escape.is_action_pressed("demolish_cancel"), "Escape cancels")


## A real left click (press and release) in the middle of a control, through the viewport.
func _click(control: Control) -> void:
	var centre := control.get_global_rect().get_center()
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = is_down
		event.position = centre
		event.global_position = centre
		root.push_input(event)
		await process_frame


func _press(tool: DemolishTool, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	tool._unhandled_input(event)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
