extends SceneTree
## Checks adding and removing resources, and building costs.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_resource_stock.gd

var WOOD: ResourceDef = load("res://data/resources/wood.tres")
var STONE: ResourceDef = load("res://data/resources/stone.tres")
var FOOD: ResourceDef = load("res://data/resources/food.tres")

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")


func _initialize() -> void:
	_test_starts_empty()
	_test_add()
	_test_add_negative_rejected()
	_test_spend_with_enough()
	_test_spend_exactly_everything()
	_test_spend_not_enough_changes_nothing()
	_test_missing_amounts()
	_test_changed_signal()
	_test_building_costs()
	_test_placing_pays_cost()
	_test_placing_fails_when_too_poor()
	_test_blocked_spot_costs_nothing()
	_test_add_resources_command()
	_test_changed_emitted_exactly_once()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_starts_empty() -> void:
	var stock := ResourceStock.new()
	_check(stock.get_amount(WOOD) == 0 and stock.get_amount(STONE) == 0 and stock.get_amount(FOOD) == 0,
		"new stock is empty")


func _test_add() -> void:
	var stock := ResourceStock.new()
	stock.add({WOOD: 100, STONE: 50})
	stock.add({WOOD: 5})
	_check(stock.get_amount(WOOD) == 105 and stock.get_amount(STONE) == 50 and stock.get_amount(FOOD) == 0,
		"adding resources adds up")


func _test_add_negative_rejected() -> void:
	var stock := _stock(10, 10, 10)
	_check(not stock.add({WOOD: -5}) and stock.get_amount(WOOD) == 10, "adding a negative amount is refused")


func _test_spend_with_enough() -> void:
	var stock := _stock(100, 50, 50)
	_check(stock.spend({WOOD: 30, STONE: 20}), "spend succeeds with enough")
	_check(stock.get_amount(WOOD) == 70 and stock.get_amount(STONE) == 30 and stock.get_amount(FOOD) == 50,
		"spend takes away the right amounts")


func _test_spend_exactly_everything() -> void:
	var stock := _stock(30, 0, 0)
	_check(stock.spend({WOOD: 30}) and stock.get_amount(WOOD) == 0, "can spend down to exactly zero")


func _test_spend_not_enough_changes_nothing() -> void:
	var stock := _stock(100, 10, 50)
	# Plenty of wood but not enough stone: nothing at all may be taken.
	_check(not stock.spend({WOOD: 50, STONE: 20}), "spend fails when stone is short")
	_check(stock.get_amount(WOOD) == 100 and stock.get_amount(STONE) == 10, "failed spend changes nothing")


func _test_missing_amounts() -> void:
	var stock := _stock(20, 5, 0)
	var missing := stock.missing({WOOD: 50, STONE: 5, FOOD: 3})
	_check(missing == {WOOD: 30, FOOD: 3}, "missing reports only what is short (30 wood, 3 food)")
	_check(stock.missing({WOOD: 10}).is_empty(), "nothing missing when affordable")


func _test_changed_signal() -> void:
	var stock := ResourceStock.new()
	var calls: Array[int] = [0]
	stock.changed.connect(func() -> void: calls[0] += 1)
	stock.add({WOOD: 10})
	stock.spend({WOOD: 5})
	stock.spend({WOOD: 500})  # fails, so no signal
	_check(calls[0] == 2, "changed fires on add and spend, not on a failed spend")


func _test_building_costs() -> void:
	_check(_house.cost == {WOOD: 30}, "house costs 30 wood")
	_check(_workshop.cost == {WOOD: 50, STONE: 20}, "workshop costs 50 wood, 20 stone")


func _test_placing_pays_cost() -> void:
	var state := GameState.new(MapData.new(10, 10), {WOOD: 100, STONE: 50, FOOD: 50})
	_check(state.execute(PlaceBuildingCommand.new(_workshop, Vector2i(0, 0))), "workshop placed with enough")
	_check(state.stock.get_amount(WOOD) == 50 and state.stock.get_amount(STONE) == 30, "placing paid 50 wood, 20 stone")


func _test_placing_fails_when_too_poor() -> void:
	var state := GameState.new(MapData.new(10, 10), {WOOD: 40, STONE: 50, FOOD: 50})
	_check(not state.can_afford(_workshop), "can't afford workshop with 40 wood")
	_check(not state.execute(PlaceBuildingCommand.new(_workshop, Vector2i(0, 0))), "placement fails when too poor")
	_check(state.buildings.is_empty() and state.stock.get_amount(WOOD) == 40, "nothing placed, nothing paid")


func _test_blocked_spot_costs_nothing() -> void:
	var map := MapData.new(10, 10)
	map.set_tile(0, 0, MapData.Tile.TREE)
	var state := GameState.new(map, {WOOD: 100, STONE: 50, FOOD: 50})
	_check(not state.execute(PlaceBuildingCommand.new(_house, Vector2i(0, 0))), "house on a tree fails")
	_check(state.stock.get_amount(WOOD) == 100, "blocked placement costs nothing")


func _test_add_resources_command() -> void:
	var state := GameState.new(MapData.new(4, 4), {WOOD: 100, STONE: 50, FOOD: 50})
	_check(state.execute(AddResourcesCommand.new({WOOD: 100, STONE: 100, FOOD: 100})), "add command applied")
	_check(state.stock.get_amount(WOOD) == 200 and state.stock.get_amount(STONE) == 150
		and state.stock.get_amount(FOOD) == 150, "add command gave +100 of each")
	_check(not state.execute(AddResourcesCommand.new({WOOD: -10})), "add command with negative amount is refused")


func _test_changed_emitted_exactly_once() -> void:
	var stock := ResourceStock.new()
	var calls: Array[int] = [0]
	stock.changed.connect(func() -> void: calls[0] += 1)
	stock.add({WOOD: 100, STONE: 100, FOOD: 100})
	_check(calls[0] == 1, "adding all three resources emits changed exactly once")

	var state := GameState.new(MapData.new(4, 4))
	calls[0] = 0
	state.stock.changed.connect(func() -> void: calls[0] += 1)
	state.execute(AddResourcesCommand.new({WOOD: 100, STONE: 100, FOOD: 100}))
	_check(calls[0] == 1, "AddResourcesCommand emits changed exactly once")

	var handler_runs: Array[int] = [0]
	var loop_stock := ResourceStock.new()
	loop_stock.changed.connect(func() -> void: handler_runs[0] += 1)
	loop_stock.add({WOOD: 1})
	loop_stock.add({WOOD: 1})
	_check(handler_runs[0] == 2, "two adds give two signals, so nothing re-triggers itself")


func _stock(wood: int, stone: int, food: int) -> ResourceStock:
	var stock := ResourceStock.new()
	stock.add({WOOD: wood, STONE: stone, FOOD: food})
	return stock


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
