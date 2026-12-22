extends SceneTree
## Checks that holding Shift (build_repeat) while placing keeps the building chosen.
## Uses the real Main scene, with the mouse over the middle of the screen. Needs no window.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_build_repeat.gd

var _failures: int = 0


func _initialize() -> void:
	var shift := InputEventKey.new()
	shift.physical_keycode = KEY_SHIFT
	shift.pressed = true
	_check(InputMap.has_action("build_repeat") and shift.is_action_pressed("build_repeat"), "Shift is the build_repeat action")

	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	var house: BuildingDef = load("res://data/buildings/house.tres")

	Input.action_press("build_repeat")
	placer.start_placing(house)
	_check(_place_on_free_spot(state, placer, house), "(setup) a house was placed with Shift held")
	_check(placer.is_placing(), "with Shift held the house stays chosen")
	Input.action_release("build_repeat")
	_check(_place_on_free_spot(state, placer, house), "(setup) a second house was placed without Shift")
	_check(not placer.is_placing(), "without Shift placing ends as before")

	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## Clicks the placer on a spot where the house fits (the preview follows the mouse, which
## has no real position here, so the spot is set after the preview update).
func _place_on_free_spot(state: GameState, placer: BuildingPlacer, house: BuildingDef) -> bool:
	var before := state.buildings.size()
	state.stockpile.add(house.cost)
	var spot: Variant = state.find_building_spot(house, Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0)))
	placer.place_at(spot as Vector2i)
	return state.buildings.size() == before + 1


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
