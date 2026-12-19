class_name ResourceBar
extends PanelContainer
## Bar at the top of the screen showing the amount of every resource in the catalog.
## Reads the stockpile (what the warehouses hold) and updates only when it sends `changed`,
## never every frame.
## Food types (any resource with food_value > 0) are not in the text row: one "Food" dropdown
## shows how many meals the stock holds, and lists each food type inside.
## One meal = the hunger it takes to fill a worker from empty (HungerDef.max_hunger).

## Draw order of the hover list: higher than every other UI panel.
const FOOD_LIST_Z := 100

var _stockpile: StockpileService
var _hunger: HungerDef
## Resources shown as plain text, in catalog order.
var _plain: Array[ResourceDef] = []
## Resources that restore hunger, in catalog order (they live in the dropdown).
var _foods: Array[ResourceDef] = []

@onready var _label: Label = $Margin/Row/Label
@onready var _food_button: Button = $Margin/Row/FoodButton
## The list of food types: appears under the Food button while the mouse is over it.
var _food_panel: PanelContainer
var _food_lines: VBoxContainer


func _ready() -> void:
	_build_food_panel()
	_food_button.mouse_entered.connect(show_food_list)
	_food_button.mouse_exited.connect(hide_food_list)


## Shows the resources listed in the catalog, in catalog order.
func setup(stockpile: StockpileService, catalog: ResourceCatalog, hunger_def: HungerDef) -> void:
	_stockpile = stockpile
	_hunger = hunger_def
	_plain.clear()
	_foods.clear()
	for resource in catalog.resources:
		if resource.food_value > 0.0:
			_foods.append(resource)
		else:
			_plain.append(resource)
	_food_button.visible = not _foods.is_empty()
	_stockpile.changed.connect(_refresh)
	_refresh()


## Meals the stock can give: all the hunger the food types can restore, divided by a full
## stomach. (Counts what the stockpile counts, so food a worker has claimed is not counted.)
func food_meals() -> float:
	return _hunger_restorable_total() / _hunger.max_hunger


## Meals one food type can give.
func meals_of(resource: ResourceDef) -> float:
	return _hunger_of(resource) / _hunger.max_hunger


## The food types in the dropdown.
func food_types() -> Array[ResourceDef]:
	return _foods


func _hunger_of(resource: ResourceDef) -> float:
	return _stockpile.total(resource) * resource.food_value * _hunger.hunger_per_food_value


func _hunger_restorable_total() -> float:
	var total := 0.0
	for resource in _foods:
		total += _hunger_of(resource)
	return total


func _refresh() -> void:
	var parts: PackedStringArray = []
	for resource in _plain:
		parts.append("%s %d" % [resource.display_name, _stockpile.total(resource)])
	_label.text = "   ·   ".join(parts)
	_refresh_food()


func _refresh_food() -> void:
	_food_button.text = "Food %.1f meals" % food_meals()
	for child in _food_lines.get_children():
		_food_lines.remove_child(child)
		child.queue_free()
	for resource in _foods:
		var line := Label.new()
		line.text = "%s %d  (%.1f meals)" % [resource.display_name, _stockpile.total(resource), meals_of(resource)]
		_food_lines.add_child(line)
	_place_food_panel()


## Shows the food types while the mouse is over the Food button.
func show_food_list() -> void:
	if _foods.is_empty():
		return
	_food_panel.visible = true
	_place_food_panel()


func hide_food_list() -> void:
	_food_panel.visible = false


func is_food_list_visible() -> bool:
	return _food_panel.visible


## The text of each line in the food list (tests).
func food_lines() -> Array[String]:
	var result: Array[String] = []
	for line in _food_lines.get_children():
		result.append((line as Label).text)
	return result


func _build_food_panel() -> void:
	_food_panel = PanelContainer.new()
	_food_panel.top_level = true   # not part of the bar's layout
	_food_panel.z_index = FOOD_LIST_Z   # drawn above the other panels (clock, Jobs tab, ...)
	_food_panel.visible = false
	_food_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_food_lines = VBoxContainer.new()
	_food_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_food_panel.add_child(_food_lines)
	add_child(_food_panel)


## Right under the Food button, as wide as its lines need.
func _place_food_panel() -> void:
	_food_panel.reset_size()
	_food_panel.global_position = _food_button.global_position + Vector2(0, _food_button.size.y + 6)
