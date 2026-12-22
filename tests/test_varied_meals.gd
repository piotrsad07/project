extends SceneTree
## The "Mix foods" switch: settlers skip what they just ate, the eating order still leads,
## wheat is never picked for variety, and the switch is saved.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_varied_meals.gd

var _failures: int = 0
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _fish: ResourceDef = load("res://data/resources/fish.tres")
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")


func _initialize() -> void:
	_test_skips_what_was_just_eaten()
	_test_switch_off()
	_test_wheat()
	_test_command_and_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _first(order: FoodOrder, foods: Array[ResourceDef], recent: Array[ResourceDef]) -> ResourceDef:
	return order.for_settler(foods, recent)[0]


func _test_skips_what_was_just_eaten() -> void:
	var order := FoodOrder.new()
	var foods: Array[ResourceDef] = [_bread, _berries, _fish]
	_check(_first(order, foods, []) == _berries, "no meals yet: the top food")
	_check(_first(order, foods, [_berries]) == _fish, "after berries: the next food")
	_check(_first(order, foods, [_berries, _fish]) == _bread, "after two: the third")
	_check(_first(order, foods, [_berries, _fish, _bread]) == _berries, "only the last 2 meals count")
	_check(_first(order, [_berries] as Array[ResourceDef], [_berries]) == _berries, "nothing else: eat it again")


func _test_switch_off() -> void:
	var order := FoodOrder.new()
	order.set_mix(false)
	_check(_first(order, [_bread, _berries] as Array[ResourceDef], [_berries]) == _berries, "off: the order alone")


func _test_wheat() -> void:
	var order := FoodOrder.new()
	_check(_first(order, [_berries, _wheat] as Array[ResourceDef], [_berries]) == _berries, "wheat is not picked for variety")


func _test_command_and_save() -> void:
	var state := GameState.new(MapData.new(8, 8))
	_check(state.food_order.mix, "Mix foods starts on")
	state.execute(SetMixFoodsCommand.new(false))
	_check(not state.food_order.mix, "the command switches it off")
	var worker := Worker.new(load("res://data/units/worker.tres"), null, Vector2i.ZERO)
	worker.record_meal(_bread)
	worker.moments.append({"text": "Feast", "points": 10, "until_hours": 80.0})
	var ctx := SaveContext.new()
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	var entry := {"recent_meals": ["bread", "nothing"], "moments": worker.moments}
	var other := Worker.new(worker.type, null, Vector2i.ZERO)
	SaveWorkerSerializer._restore_mood(JSON.parse_string(JSON.stringify(entry)), other, ctx)
	_check(other.recent_meals == ([_bread] as Array[ResourceDef]), "meals come back, unknown ids are dropped")
	_check(other.moments.size() == 1 and other.moments[0]["points"] == 10, "moments come back")
	_check(SaveValidator.is_well_formed({"mix_foods": false, "workers": [entry]}), "the new entries pass the validator")


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", text)
