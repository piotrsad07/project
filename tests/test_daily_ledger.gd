extends SceneTree
## The daily counts: today on the first day, then yesterday; skipped days are empty; saving;
## and the Stores scroll showing them and moving foods.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_daily_ledger.gd

const TEMP_PATH := "user://test_daily_ledger.cfg"

var _failures: int = 0
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


func _initialize() -> void:
	_test_days()
	_test_save_round_trip()
	await _test_panel()
	DirAccess.remove_absolute(TEMP_PATH)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _next_day(state: GameState, days: int = 1) -> void:
	state.clock.total_hours += days * state.clock.def.hours_per_day


func _test_days() -> void:
	var state := GameState.new(MapData.new(8, 8))
	state.ledger.record(DailyLedger.MADE, _berries, 4)
	state.ledger.record(DailyLedger.MADE, _berries, 3)
	state.ledger.record(DailyLedger.USED, _berries, 0)
	_check(not state.ledger.has_yesterday() and state.ledger.shown(DailyLedger.MADE, _berries) == 7, "the first day shows today so far")
	_next_day(state)
	state.ledger.record(DailyLedger.MADE, _berries, 1)
	_check(state.ledger.has_yesterday() and state.ledger.shown(DailyLedger.MADE, _berries) == 7, "then yesterday's whole day")
	_next_day(state)
	_check(state.ledger.shown(DailyLedger.MADE, _berries) == 1, "the counts move on by one day")
	_next_day(state, 3)
	_check(state.ledger.shown(DailyLedger.MADE, _berries) == 0, "a day with nothing counted is empty")


func _test_save_round_trip() -> void:
	var state := GameState.new(MapData.new(8, 8))
	state.ledger.record(DailyLedger.USED, _bread, 2)
	_next_day(state)
	state.ledger.record(DailyLedger.ROTTED, _bread, 1)
	var saved: Variant = JSON.parse_string(JSON.stringify(state.ledger.to_dictionary()))
	_check(SaveValidator._matches(saved, SaveValidator.SHAPE["day_tally"]), "the saved counts pass the save check")
	var loaded := GameState.new(MapData.new(8, 8))
	loaded.clock.total_hours = state.clock.total_hours
	loaded.ledger.read(saved)
	_check(loaded.ledger.shown(DailyLedger.USED, _bread) == 2, "yesterday survives saving")
	_next_day(loaded)
	_check(loaded.ledger.shown(DailyLedger.ROTTED, _bread) == 1, "today survives saving")


func _test_panel() -> void:
	DirAccess.remove_absolute(TEMP_PATH)
	var state := StateFactory.with_goods(MapData.new(8, 8), {_berries: 5} as Dictionary[ResourceDef, int])
	var pins := ResourcePins.new(_catalog, TEMP_PATH)
	var panel: ResourcesPanel = (load("res://ui/ResourcesPanel.tscn") as PackedScene).instantiate()
	root.add_child(panel)
	await process_frame
	panel.setup(state.stockpile, _catalog, pins, state)
	_check(panel.day_text(_berries) == "", "nothing counted shows nothing")
	state.ledger.record(DailyLedger.MADE, _berries, 12)
	state.ledger.record(DailyLedger.USED, _berries, 8)
	_check(panel.day_text(_berries) == "+12  −8", "made and used are shown beside the total")
	var first := panel.food_order_shown()[0]
	panel.move_food(first, 1)
	_check(panel.food_order_shown()[1] == first, "the down arrow moves a food later")
	panel.move_food(first, -1)
	panel.move_food(first, -1)
	_check(panel.food_order_shown()[0] == first, "the up arrow stops at the top")


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
