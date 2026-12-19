extends SceneTree
## Checks the building label: the selected building shows its name (plus status on a
## second line), deselecting goes back to the status only.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_building_label.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.get("game_state")
	var view: BuildingsView = main.get_node("BuildingsView")
	var spot: Variant = state.find_building_spot(_house, Vector2i(5, 5))
	var command := PlaceBuildingCommand.new(_house, spot as Vector2i)
	state.execute(command)
	var building := command.site
	state.finish_construction(building)
	await process_frame
	view._process(0.0)
	_check(view.status_text_of(building) == "", "an unselected building without status has no label")
	view.set_selected(building)
	_check(view.status_text_of(building) == building.display_name, "selected: the label shows the name")
	building.status = "No trees"
	view._process(0.0)
	_check(view.status_text_of(building) == building.display_name + "\nNo trees",
			"the status is on the second line")
	view.set_selected(null)
	_check(view.status_text_of(building) == "No trees", "deselected: status only")
	building.status = ""
	view._process(0.0)
	_check(view.status_text_of(building) == "", "and hidden when the status is empty")
	view.set_selected(building)
	state.remove_building(building)
	await process_frame
	view._process(0.0)
	_check(view.status_text_of(building) == "", "removing the selected building leaves no label")
	view.set_selected(null)
	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)
