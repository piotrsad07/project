extends SceneTree
## Checks when demolishing asks first (DemolishWarning) and what the question says.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_demolish_warning.gd

var _failures: int = 0


func _initialize() -> void:
	var state := GameState.new(MapData.new(30, 30))
	var house := state.add_building(load("res://data/buildings/house.tres"), Vector2i(2, 2))
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), Vector2i(8, 2))
	var store := state.add_building(load("res://data/buildings/storehouse.tres"), Vector2i(14, 2))
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var settler: UnitDef = load("res://data/units/worker.tres")
	var nobody: Array[Worker] = []

	_check(DemolishWarning.question(state, house, nobody) == "", "an empty house goes without asking")
	var two: Array[Worker] = [Worker.new(settler, house, Vector2i.ZERO), Worker.new(settler, house, Vector2i.ZERO)]
	var lived_in := DemolishWarning.question(state, house, two)
	_check(lived_in.begins_with("Demolish %s?" % house.display_name), "the question names the house (%s)" % lived_in)
	_check(lived_in.contains("2 people live here."), "it says who lives there (%s)" % lived_in)

	state.assign_worker(two[0], cutter)
	_check(DemolishWarning.question(state, cutter, nobody).contains("1 person works here."), "a staffed workshop asks")

	store.storage.deposit(wood, 12)
	var stored := DemolishWarning.question(state, store, nobody)
	_check(stored.contains("12") and stored.contains("fall on the ground"), "warehouse goods are named (%s)" % stored)

	state.unassign_worker(two[0])
	cutter.storage.deposit(wood, 3)
	_check(DemolishWarning.question(state, cutter, nobody).contains("be lost"), "workshop goods would be lost")

	var site := state.add_construction_site(load("res://data/buildings/house.tres"), Vector2i(20, 2))
	site.storage.deposit(wood, 2)
	_check(DemolishWarning.question(state, site, two) == "", "a construction site never asks")

	print("DEMOLISH WARNING TESTS %s" % ("PASSED" if _failures == 0 else "FAILED (%d)" % _failures))
	quit(_failures)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
