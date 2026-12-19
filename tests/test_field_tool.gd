extends SceneTree
## The field tool in the real scene: the Add field (F) and Remove field (Shift+F) buttons and
## keys, dragging a rectangle with a green (allowed) or red (too far) preview, applying it with a
## command, refusing, cancelling and mode switching. No window or mouse needed: the tool's
## cell-level methods stand in for the mouse.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_field_tool.gd

var _failures: int = 0


func _initialize() -> void:
	_test_input_actions()
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var tool: FieldTool = main.get("field_tool")
	var selector: BuildingSelector = main.get("building_selector")
	var panel: BuildPanel = main.get_node("UI/BuildPanel")
	var spot := _find_grass_area(state.map, 9, 8)
	var farm := state.add_building(load("res://data/buildings/farmhouse.tres"), spot)
	var house := state.add_building(load("res://data/buildings/house.tres"), spot + Vector2i(0, 5))
	await process_frame
	var add_button := _find_button(panel, "Add field (F)")
	var remove_button := _find_button(panel, "Remove field (Shift+F)")
	_check(add_button != null and not add_button.visible, "the add button exists and is hidden with nothing selected")
	_check(remove_button != null and not remove_button.visible, "the remove button exists and is hidden")
	_check(_find_button(panel, "Farmhouse 2x2 · 30 Wood") != null or _has_farmhouse_button(panel), "the build panel has a farmhouse button")

	selector.select_cell(house.grid_position)
	_check(not add_button.visible, "the buttons stay hidden for a house")
	_check(not tool.start(house, FieldTool.Mode.ADD), "the tool does not start for a house")
	main.call("_on_field_tool_selected", FieldTool.Mode.ADD)
	_check(not tool.is_active(), "the add key does nothing for a house")

	selector.select_cell(farm.grid_position)
	_check(add_button.visible and remove_button.visible, "the buttons show for a selected farmhouse")
	add_button.pressed.emit()
	_check(tool.is_active() and main.call("_is_mouse_tool_active"), "pressing Add starts the tool, and other clicks step aside")

	# A valid drag: green, then applied on release.
	var rect := Rect2i(spot.x + 3, spot.y, 3, 2)
	tool.begin_drag(rect.position)
	tool.update_drag(rect.end - Vector2i.ONE)
	_check(tool.is_dragging() and tool.drag_rect() == rect, "dragging from one corner to the other makes that rectangle")
	_check(tool.preview_is_valid(), "a rectangle near the farmhouse is valid")
	_check(tool.shown_tile_count() == 6, "the preview shows the 6 tiles that would become fields")
	_check(tool.tint().g > tool.tint().r, "the preview is green")
	tool.finish_drag()
	_check(state.fields.cells_of(farm).size() == 6, "letting go makes the 6 tiles fields")
	_check(not tool.is_active(), "the tool ends after a successful drag")
	_check(tool.shown_tile_count() == 0, "the preview is hidden again")

	# Dragging backwards gives the same rectangle.
	var messages: Array[String] = []
	tool.message.connect(func(text: String) -> void: messages.append(text))
	add_button.pressed.emit()
	tool.begin_drag(rect.end - Vector2i.ONE + Vector2i(0, 3))
	tool.update_drag(rect.position + Vector2i(0, 3))
	_check(tool.drag_rect() == Rect2i(rect.position + Vector2i(0, 3), rect.size), "dragging backwards gives the same kind of rectangle")
	tool.cancel()

	# A too-far drag: red, refused, tool stays on.
	add_button.pressed.emit()
	var far := farm.footprint_centre() + Vector2(farm.type.max_field_distance + 5, 0)
	tool.begin_drag(Vector2i(far))
	tool.update_drag(Vector2i(far) + Vector2i(2, 2))
	_check(not tool.preview_is_valid(), "a rectangle too far away is not valid")
	_check(tool.tint().r > tool.tint().g, "the preview is red")
	tool.finish_drag()
	_check(state.fields.cells_of(farm).size() == 6, "a too-far rectangle changes nothing")
	_check(tool.is_active() and not tool.is_dragging(), "the tool stays on after a refused drag")
	_check(messages.size() == 1 and messages[0].contains("Too far from the farmhouse"), "a refused drag says why")

	# Remove mode.
	remove_button.pressed.emit()
	_check(tool.is_active() and tool.mode() == FieldTool.Mode.REMOVE, "pressing Remove starts the tool in remove mode")
	var part := Rect2i(rect.position, Vector2i(3, 1))
	tool.begin_drag(part.position)
	tool.update_drag(part.end - Vector2i.ONE)
	_check(tool.preview_is_valid() and tool.shown_tile_count() == 3, "the remove preview shows the 3 field tiles in the rectangle")
	tool.finish_drag()
	_check(state.fields.cells_of(farm).size() == 3 and not tool.is_active(), "letting go removes those 3 fields and ends the tool")
	remove_button.pressed.emit()
	tool.begin_drag(spot + Vector2i(10, 6))
	tool.finish_drag()
	_check(tool.is_active() and messages.back().contains("No fields"), "removing where there are no fields is refused and the tool stays on")

	# Cancel with the action and the keys.
	var cancel := InputEventAction.new()
	cancel.action = "field_cancel"
	cancel.pressed = true
	tool._unhandled_input(cancel)
	_check(not tool.is_active() and selector.selected() == farm, "field_cancel leaves the tool and keeps the selection")
	var key := InputEventAction.new()
	key.action = "add_field"
	key.pressed = true
	main._unhandled_input(key)
	_check(tool.is_active() and tool.mode() == FieldTool.Mode.ADD, "the add_field key starts the tool")
	tool.cancel()
	key.action = "remove_field"
	main._unhandled_input(key)
	_check(tool.is_active() and tool.mode() == FieldTool.Mode.REMOVE, "the remove_field key starts remove mode")

	# Mode switching.
	panel.demolish_selected.emit()
	_check(not tool.is_active(), "starting demolish mode ends the tool")
	selector.select_cell(farm.grid_position)
	add_button.pressed.emit()
	selector.deselect()
	_check(not tool.is_active() and not add_button.visible, "deselecting ends the tool and hides the buttons")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_input_actions() -> void:
	for action in ["add_field", "remove_field", "field_confirm", "field_cancel"]:
		_check(InputMap.has_action(action), "the Input Map has %s" % action)
	var f := InputEventKey.new()
	f.physical_keycode = KEY_F
	f.pressed = true
	_check(f.is_action("add_field", true), "F is add_field")
	_check(not f.is_action("remove_field", true), "plain F is not remove_field")
	var shift_f := InputEventKey.new()
	shift_f.physical_keycode = KEY_F
	shift_f.shift_pressed = true
	shift_f.pressed = true
	_check(shift_f.is_action("remove_field", true), "Shift+F is remove_field")
	_check(not shift_f.is_action("add_field", true), "Shift+F is not add_field (exact match)")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	_check(esc.is_action("field_cancel"), "Esc is field_cancel")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	_check(right.is_action("field_cancel"), "right-click is field_cancel")
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	_check(left.is_action("field_confirm"), "left-click is field_confirm")


func _has_farmhouse_button(panel: BuildPanel) -> bool:
	for child in panel.get_node("Margin/Buttons").get_children():
		if child is Button and (child as Button).text.begins_with("Farmhouse"):
			return true
	return false


func _find_button(panel: BuildPanel, text: String) -> Button:
	for child in panel.get_node("Margin/Buttons").get_children():
		if child is Button and (child as Button).text == text:
			return child
	return null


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
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
