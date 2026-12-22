extends SceneTree
## The eating order: data defaults, the player's command, settlers picking the highest food they
## can reach (not just the nearest), new foods slotting in, and saving.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_food_order.gd

var _failures: int = 0
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_defaults()
	_test_command()
	_test_finder_follows_the_order()
	_test_new_food_slots_in()
	_test_save_round_trip()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _foods() -> Array[ResourceDef]:
	var foods: Array[ResourceDef] = []
	foods.assign(_catalog.resources.filter(func(res: ResourceDef) -> bool: return res.food_value > 0.0))
	return foods


func _test_defaults() -> void:
	var order := FoodOrder.new().ordered(_foods())
	_check(order[0] == _berries, "berries are eaten first by default")
	_check(order[order.size() - 1] == _wheat, "raw wheat is eaten last by default")


func _test_command() -> void:
	var state := GameState.new(MapData.new(8, 8))
	_check(not state.execute(SetFoodOrderCommand.new([] as Array[ResourceDef])), "an empty list is refused")
	_check(not state.execute(SetFoodOrderCommand.new([_wood] as Array[ResourceDef])), "wood is not food")
	_check(not state.execute(SetFoodOrderCommand.new([_bread, _bread] as Array[ResourceDef])), "no food twice")
	_check(state.execute(SetFoodOrderCommand.new([_bread, _berries] as Array[ResourceDef])), "a list of foods is accepted")
	_check(state.food_order.ordered([_berries, _bread] as Array[ResourceDef])[0] == _bread, "the player's list counts")


func _test_finder_follows_the_order() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, _terrain)
	var near := state.add_building(_storehouse, Vector2i(4, 2))
	var far := state.add_building(_storehouse, Vector2i(22, 2))
	near.storage.deposit(_bread, 5)
	far.storage.deposit(_berries, 5)
	var finder := FoodFinder.new(state, service)
	var choice := finder.find_nearest(Vector2i(2, 8))
	_check(choice.get("resource") == _berries and choice.get("building") == far, "the higher food wins over the nearer one")
	state.execute(SetFoodOrderCommand.new([_bread, _berries] as Array[ResourceDef]))
	choice = finder.find_nearest(Vector2i(2, 8))
	_check(choice.get("resource") == _bread and choice.get("building") == near, "after reordering, bread is chosen")
	far.storage.deposit(_bread, 5)
	_check(finder.find_nearest(Vector2i(2, 8)).get("building") == near, "of one food, the nearest store is used")
	near.storage.remove_available(_bread, 5)
	far.storage.remove_available(_bread, 5)
	_check(finder.find_nearest(Vector2i(2, 8)).get("resource") == _berries, "when the first food runs out, the next is eaten")


func _test_new_food_slots_in() -> void:
	var order := FoodOrder.new()
	order.set_order([_bread, _wheat] as Array[ResourceDef])
	var result := order.ordered([_wheat, _bread, _berries] as Array[ResourceDef])
	_check(result[0] == _berries and result[1] == _bread and result[2] == _wheat, "an unlisted food goes by its eat_order, ahead of wheat")


func _test_save_round_trip() -> void:
	var order := FoodOrder.new()
	order.set_order([_wheat, _bread] as Array[ResourceDef])
	var loaded := FoodOrder.new()
	loaded.read(JSON.parse_string(JSON.stringify(order.to_array())))
	_check(loaded.to_array() == order.to_array(), "the order survives saving")


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
