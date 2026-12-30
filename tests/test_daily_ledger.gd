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
	_test_counting_in_the_game()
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


## The game's own rules count: paying, a recipe, gathering, building and rot.
func _test_counting_in_the_game() -> void:
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var state := StateFactory.with_goods(MapData.new(30, 20), {wood: 50, _berries: 40} as Dictionary[ResourceDef, int])
	state.stockpile.spend({wood: 4} as Dictionary[ResourceDef, int])
	_check(state.ledger.shown(DailyLedger.USED, wood) == 4, "paying from the stores counts as used")
	VisitorSystem.take_food(state, _berries.food_value * 3)
	_check(state.ledger.shown(DailyLedger.USED, _berries) == 3, "food given to guests counts as used once, not twice")
	var store := state.add_building(load("res://data/buildings/storehouse.tres"), Vector2i(14, 2))
	store.storage.deposit(_berries, 20)
	var life: LifeDef = load("res://data/life.tres")
	var before := store.storage.get_amount(_berries)
	Spoilage.on_new_day(state, life)
	var rotten := state.ledger.shown(DailyLedger.ROTTED, _berries)
	_check(rotten > 0 and rotten >= before - store.storage.get_amount(_berries), "rot counts as rotted")
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var worker := system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(2, 2))
	worker.gathered.emit(_berries, 3)
	_check(state.ledger.shown(DailyLedger.MADE, _berries) == 3, "gathered goods count as made")
	var site := state.add_construction_site(load("res://data/buildings/woodcutter.tres"), Vector2i(2, 8))
	var needed := site.construction.cost()
	for resource in needed:
		site.construction.materials.deposit(resource, needed[resource])
	var used_before := state.ledger.shown(DailyLedger.USED, wood)
	state.finish_construction(site)
	_check(state.ledger.shown(DailyLedger.USED, wood) == used_before + needed.get(wood, 0), "building materials count as used")


func _test_panel() -> void:
	DirAccess.remove_absolute(TEMP_PATH)
	var state := StateFactory.with_goods(MapData.new(8, 8), {_berries: 5} as Dictionary[ResourceDef, int])
	var pins := ResourcePins.new(_catalog, TEMP_PATH)
	var panel: ResourcesPanel = (load("res://ui/ResourcesPanel.tscn") as PackedScene).instantiate()
	root.add_child(panel)
	await process_frame
	panel.setup(state.stockpile, _catalog, pins, state)
	panel.open()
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
