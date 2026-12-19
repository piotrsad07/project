extends SceneTree
## The resource bar: plain resources as text, food types in one "Food" dropdown that shows meals.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_resource_bar.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")


func _initialize() -> void:
	await _test_meals_and_dropdown()
	await _test_new_food_type()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_bar(stockpile: StockpileService, catalog: ResourceCatalog) -> ResourceBar:
	var bar: ResourceBar = (load("res://ui/ResourceBar.tscn") as PackedScene).instantiate()
	root.add_child(bar)
	await process_frame
	bar.setup(stockpile, catalog, _hunger)
	return bar


func _test_meals_and_dropdown() -> void:
	var state := GameState.new(MapData.new(20, 20))
	var store := state.add_building(_store, Vector2i(2, 2))
	store.storage.put_back(_food, 50)
	store.storage.put_back(_wood, 30)
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	var bar := await _make_bar(state.stockpile, catalog)
	var label: Label = bar.get_node("Margin/Row/Label")
	var button: Button = bar.get_node("Margin/Row/FoodButton")
	var per_meal := _hunger.max_hunger
	var expected := 50.0 * _food.food_value * _hunger.hunger_per_food_value / per_meal
	_check(is_equal_approx(bar.food_meals(), expected), "50 food = %.1f meals (got %.2f)" % [expected, bar.food_meals()])
	_check(button.text == "Food %.1f meals" % expected, "the button shows the meals: '%s'" % button.text)
	_check(label.text.contains("Wood 30") and not label.text.contains("Food") and not label.text.contains("Berries"), "food is not in the text row: '%s'" % label.text)
	_check(bar.food_types().has(_food) and bar.food_types().has(_berries) and not bar.food_types().has(_wood), "the dropdown holds every food type and no other")
	_check(bar.food_lines().size() == bar.food_types().size(), "one line per food type")
	_check(bar.food_lines()[bar.food_types().find(_food)].begins_with("Travel rations 50"), "the starter food is called Travel rations")
	# The list appears while the mouse is over the button and goes away when it leaves.
	_check(not bar.is_food_list_visible(), "the list is hidden at first")
	button.mouse_entered.emit()
	_check(bar.is_food_list_visible(), "hovering the Food button shows the list")
	var panel: Control = bar.get_child(bar.get_child_count() - 1)
	_check(panel.top_level and panel.z_index > 0 and panel.z_index == ResourceBar.FOOD_LIST_Z, "the list is drawn above the other UI panels")
	button.mouse_exited.emit()
	_check(not bar.is_food_list_visible(), "moving the mouse away hides it")
	_check(not (button is MenuButton), "it is a plain button, no click needed")
	store.storage.put_back(_berries, 20)
	var more := 20.0 * _berries.food_value * _hunger.hunger_per_food_value / per_meal
	_check(is_equal_approx(bar.food_meals(), expected + more), "20 berries add %.1f meals (stock changes refresh the bar)" % more)
	_check(bar.food_lines()[bar.food_types().find(_berries)].contains("Berries 20"), "the berries line shows 20")
	# Food a worker has claimed is not counted twice.
	store.storage.reserve_take(_berries, 20)
	_check(is_equal_approx(bar.food_meals(), expected), "claimed food leaves the total")
	bar.queue_free()
	await process_frame


## A resource with food_value > 0 appears in the dropdown without any code change.
func _test_new_food_type() -> void:
	var fish := ResourceDef.new()
	fish.id = &"fish"
	fish.display_name = "Fish"
	fish.food_value = 2.0
	var catalog := ResourceCatalog.new()
	catalog.resources = [_wood, fish]
	var state := GameState.new(MapData.new(20, 20))
	var bar := await _make_bar(state.stockpile, catalog)
	_check(bar.food_types().size() == 1 and bar.food_types()[0] == fish, "a new food type goes into the dropdown")
	var button: Button = bar.get_node("Margin/Row/FoodButton")
	_check(button.visible, "the dropdown is shown when there is a food type")
	var no_food := ResourceCatalog.new()
	no_food.resources = [_wood]
	var bar2 := await _make_bar(state.stockpile, no_food)
	_check(not (bar2.get_node("Margin/Row/FoodButton") as Button).visible, "no food types: no dropdown")
	bar2.show_food_list()
	_check(not bar2.is_food_list_visible(), "no food types: nothing to show on hover")
	bar.queue_free()
	bar2.queue_free()
	await process_frame


func _check(condition: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", label])
	if not condition:
		_failures += 1
