extends SceneTree
## The Resources panel (rows, totals, pin buttons) and the pinned stack in the corner.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_resources_panel.gd

const TEMP_PATH := "user://test_resources_panel.cfg"

var _failures: int = 0


func _initialize() -> void:
	DirAccess.remove_absolute(TEMP_PATH)
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var stone: ResourceDef = load("res://data/resources/stone.tres")
	var berries: ResourceDef = load("res://data/resources/berries.tres")
	var food: ResourceDef = load("res://data/resources/food.tres")
	var wheat: ResourceDef = load("res://data/resources/wheat.tres")
	var goods: Dictionary[ResourceDef, int] = {wood: 12, berries: 5, food: 3, wheat: 7}
	var state := StateFactory.with_goods(MapData.new(8, 8), goods)
	var stock := state.stockpile
	var pins := ResourcePins.new(catalog, TEMP_PATH)
	pins.load_or_default()

	var panel: ResourcesPanel = (load("res://ui/ResourcesPanel.tscn") as PackedScene).instantiate()
	var stack: PinnedResources = (load("res://ui/PinnedResources.tscn") as PackedScene).instantiate()
	root.add_child(panel)
	root.add_child(stack)
	await process_frame
	panel.setup(stock, catalog, pins)
	panel.open()
	stack.setup(stock, pins)

	_check_panel(panel, catalog, wood, stone, berries, food, wheat)
	_check_stack(stack, stock, pins, wood, stone, berries, wheat)
	_check_anchors(stack)

	DirAccess.remove_absolute(TEMP_PATH)
	print("test_resources_panel: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(_failures)


func _check_panel(panel: ResourcesPanel, catalog: ResourceCatalog, wood: ResourceDef, stone: ResourceDef, berries: ResourceDef, food: ResourceDef, wheat: ResourceDef) -> void:
	_check(panel.row_count() == catalog.resources.size(), "one row per resource of the catalog")
	_check(panel.total_text(wood) == "12", "wood total 12")
	_check(panel.total_text(stone) == "0", "stone total 0")
	_check(panel.total_text(berries) == "5" and panel.total_text(food) == "3" and panel.total_text(wheat) == "7", "food is listed by type")
	var all_text := _all_label_text(panel)
	_check(not all_text.to_lower().contains("meal"), "no meals in the panel")
	_check(all_text.contains("Resources"), "the title says Resources")
	_check(panel.pin_button(wood).button_pressed and panel.pin_button(stone).button_pressed and panel.pin_button(berries).button_pressed, "wood, stone and berries start pinned")
	_check(not panel.pin_button(food).button_pressed and not panel.pin_button(wheat).button_pressed, "food and wheat start unpinned")
	_check(panel.pin_button(wheat).tooltip_text == "Pin to the corner" and panel.pin_button(wood).tooltip_text == "Unpin", "pin tooltips")


func _check_stack(stack: PinnedResources, stock: StockpileService, pins: ResourcePins, wood: ResourceDef, stone: ResourceDef, berries: ResourceDef, wheat: ResourceDef) -> void:
	_check(stack.shown().size() == 3, "the stack shows the 3 default pins")
	_check(stack.shown().has(wood) and stack.shown().has(stone) and stack.shown().has(berries), "the default pins are wood, stone and berries")
	_check(stack.number_text(wood) == "12" and stack.number_text(stone) == "0", "the stack numbers match the stores")
	_check(stack.visible, "the stack is visible with pins")
	# Pin wheat through the panel button: the stack follows, in catalog order.
	pins.toggle(wheat)
	_check(stack.shown().has(wheat) and stack.shown().size() == 4, "pinning wheat adds it")
	var order := stack.shown()
	var catalog_order: Array[ResourceDef] = pins.pinned()
	_check(order == catalog_order, "the stack keeps catalog order")
	pins.toggle(wheat)
	_check(not stack.shown().has(wheat), "unpinning removes it")
	stock.add({wood: 3} as Dictionary[ResourceDef, int])
	_check(stack.number_text(wood) == "15", "the stack follows the stock")
	for res in pins.pinned():
		pins.set_pinned(res, false)
	_check(stack.shown().is_empty() and not stack.visible, "the stack hides when nothing is pinned")
	pins.set_pinned(wood, true)
	_check(stack.visible and stack.shown().size() == 1 and stack.shown()[0] == wood, "it comes back with a pin")


func _check_anchors(stack: PinnedResources) -> void:
	_check(is_equal_approx(stack.anchor_left, 1.0) and is_equal_approx(stack.anchor_right, 1.0), "anchored to the right")
	_check(is_equal_approx(stack.anchor_top, 1.0) and is_equal_approx(stack.anchor_bottom, 1.0), "anchored to the bottom")
	_check(stack.grow_horizontal == Control.GROW_DIRECTION_BEGIN and stack.grow_vertical == Control.GROW_DIRECTION_BEGIN, "grows up and left")
	_check(is_equal_approx(stack.offset_right, -16.0) and is_equal_approx(stack.offset_bottom, -16.0), "16 px margins")
	_check(stack.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the stack itself ignores the mouse")


func _all_label_text(node: Node) -> String:
	var text := ""
	if node is Label:
		text += (node as Label).text + "\n"
	for child in node.get_children():
		text += _all_label_text(child)
	return text


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		_failures += 1
		print("  FAIL: ", message)
