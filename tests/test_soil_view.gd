extends SceneTree
## The tired soil view: its colours, Shift+F3, the build menu button, and the farm panel's lines.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_soil_view.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var overlay: MapOverlayView = main.map_overlay
	var view: SoilView = main.soil_view
	var farm := state.add_building(load("res://data/buildings/farmhouse.tres"), Vector2i(2, 2))
	var cells: Array[Vector2i] = [Vector2i(20, 20), Vector2i(21, 20), Vector2i(22, 20)]
	state.fields.add_cells(farm, cells)
	state.fields.import_soil([[21, 20, "wheat", 1], [22, 20, "wheat", 3], [30, 30, "wheat", 2]])

	var key := InputEventKey.new()
	key.physical_keycode = KEY_F3
	key.shift_pressed = true
	key.pressed = true
	root.push_input(key)
	_check(view.is_showing(), "Shift+F3 opens the view")
	var shown := overlay.shown_cells()
	_check(shown.size() == 4, "the fields and the tired bare ground, got %d" % shown.size())
	_check(shown.get(Vector2i(20, 20)) == SoilView.FRESH_COLOR, "fresh")
	_check(shown.get(Vector2i(21, 20)) == SoilView.LITTLE_COLOR, "a little tired")
	_check(shown.get(Vector2i(22, 20)) == SoilView.WORST_COLOR, "very tired")
	_check(shown.get(Vector2i(30, 30)) == SoilView.TIRED_COLOR, "tired ground without a field")
	_check(overlay.key_texts().size() == 4, "a colour key")

	var button := main.find_child("SoilView", true, false)
	var menu_button := (main.get_node("UI/BuildPanel") as Node).find_child("SoilView", true, false) as Button
	_check(button != null and menu_button.button_pressed, "the build menu button is pressed in")
	menu_button.pressed.emit()
	_check(not view.is_showing() and not menu_button.button_pressed, "the button closes it")

	overlay.show_view(&"other", shown, [] as Array[Dictionary])
	view.toggle()
	_check(view.is_showing(), "it replaces another view")

	var panel: BuildingPanel = main.get_node("UI/BuildingPanel")
	panel.show_building(farm)
	_check(panel.field_text().contains("1 of 3 tiles tired of wheat."), "panel line: " + panel.field_text())

	print("test_soil_view: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
