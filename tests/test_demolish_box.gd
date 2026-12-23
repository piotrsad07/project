extends SceneTree
## Checks the demolish box and the Delete key in the real Main scene. Needs no window.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_demolish_box.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var tool: DemolishTool = main.get_node("DemolishTool")
	var box: DemolishBox = tool.get_node("DemolishBox")
	var dialog: ConfirmDialog = main.confirm_dialog
	var messages: Array[String] = []
	tool.demolished.connect(func(text: String) -> void: messages.append(text))
	var house_def: BuildingDef = load("res://data/buildings/house.tres")
	var road: RoadDef = load("res://data/roads/dirt_road.tres")

	var spot := TestHelpers.find_grass_area(state.map, 8, 4)
	var first := state.add_building(house_def, spot)
	var second := state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(4, 0))
	state.add_road(road, spot + Vector2i(1, 2))
	await process_frame

	tool.start()
	var everything := Rect2(Vector2.ZERO, Vector2(root.size))
	# Far bigger than any window, so where the camera looks doesn't matter.
	var caught := box.buildings_in(Rect2(-100000, -100000, 200000, 200000))
	_check(first in caught and second in caught, "a huge box catches both buildings")
	_check(box.buildings_in(Rect2(-90000, -90000, 2, 2)).is_empty(), "a box elsewhere catches nothing")

	var both: Array[PlacedBuilding] = [first, second]
	tool.demolish_all(both)
	_check(dialog.visible and dialog.dialog_text.begins_with("Demolish 2 buildings?"), "two buildings ask first: %s" % dialog.dialog_text)
	_check(box.mark_count() == 2, "both stay red while asked")
	dialog.get_cancel_button().pressed.emit()
	await process_frame
	_check(state.buildings.has(first) and state.buildings.has(second) and box.mark_count() == 0, "Cancel removes nothing")
	tool.demolish_all(both)
	dialog.get_ok_button().pressed.emit()
	await process_frame
	_check(not state.buildings.has(first) and not state.buildings.has(second), "OK removes both")
	_check(state.road_at(spot + Vector2i(1, 2)) != null, "the road stays")
	_check(messages.size() == 1 and messages[0].begins_with("Demolished 2 buildings"), "one message: %s" % [messages])
	tool.cancel()

	await _test_delete_key(main, state, spot, house_def)
	_test_move_site(state, spot)
	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_delete_key(main: Node, state: GameState, spot: Vector2i, house_def: BuildingDef) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_DELETE
	event.pressed = true
	_check(event.is_action_pressed("demolish_selected"), "Delete is the demolish_selected key")
	var house := state.add_building(house_def, spot + Vector2i(0, 3))
	var selector: BuildingSelector = main.building_selector
	selector.select_cell(house.grid_position)
	var field := LineEdit.new()
	main.get_node("UI").add_child(field)
	field.grab_focus()
	root.push_input(event)
	await process_frame
	_check(state.buildings.has(house), "Delete does nothing while typing")
	field.queue_free()
	await process_frame
	root.push_input(event)
	await process_frame
	var dialog: ConfirmDialog = main.confirm_dialog
	if dialog.visible:
		dialog.get_ok_button().pressed.emit()
		await process_frame
	_check(not state.buildings.has(house), "Delete demolishes the selected building")


func _test_move_site(state: GameState, spot: Vector2i) -> void:
	var building := PlacedBuilding.new(load("res://data/buildings/house.tres"), spot)
	var site := PlacedBuilding.new(building.type, spot)
	site.move_of = building
	var caught: Array[PlacedBuilding] = [site, building]
	_check(DemolishMany.targets(caught) == ([building] as Array[PlacedBuilding]), "a move site goes with its building")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
