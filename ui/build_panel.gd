class_name BuildPanel
extends PanelContainer
## Small panel with one button per building type (showing size and cost)
## and one per road type.

## Sent when the player clicks a building button.
signal building_selected(type: BuildingDef)
## Sent when the player clicks a road button.
signal road_selected(road: RoadDef)
## Sent when the player clicks the Demolish button.
signal demolish_selected
## Sent when the player clicks the Jobs button (opens or closes the Jobs tab).
signal jobs_selected
## Sent when the player clicks the "Set work area" button (shown only for a selected building
## with a work radius).
signal work_area_selected
## Sent when the player clicks "Add field" or "Remove field" (shown only for a selected farmhouse).
signal add_field_selected
signal remove_field_selected

## Which buildings appear in the panel. Add more .tres files here in the Inspector.
@export var building_types: Array[BuildingDef] = []
## Which roads appear in the panel.
@export var road_types: Array[RoadDef] = []

@onready var _buttons: VBoxContainer = $Margin/Buttons

var _work_area_button: Button
var _add_field_button: Button
var _remove_field_button: Button


func _ready() -> void:
	for type in building_types:
		_add_button(type)
	for road in road_types:
		_add_road_button(road)
	_make_button("Demolish").pressed.connect(demolish_selected.emit)
	_make_button("Jobs (J)").pressed.connect(jobs_selected.emit)
	_work_area_button = _make_button("Set work area (G)")
	_work_area_button.pressed.connect(work_area_selected.emit)
	_work_area_button.visible = false
	_add_field_button = _make_button("Add field (F)")
	_add_field_button.pressed.connect(add_field_selected.emit)
	_remove_field_button = _make_button("Remove field (Shift+F)")
	_remove_field_button.pressed.connect(remove_field_selected.emit)
	show_field_buttons(false)


## Shows or hides the "Set work area" button (shown while a building with a work radius is selected).
func show_work_area_button(shown: bool) -> void:
	_work_area_button.visible = shown


## Shows or hides the field buttons (shown while a farmhouse is selected).
func show_field_buttons(shown: bool) -> void:
	_add_field_button.visible = shown
	_remove_field_button.visible = shown


func _add_button(type: BuildingDef) -> void:
	var text := "%s %dx%d · %s" % [type.display_name, type.footprint.x, type.footprint.y,
		StockpileService.describe(type.cost)]
	_make_button(text).pressed.connect(building_selected.emit.bind(type))


func _add_road_button(road: RoadDef) -> void:
	var text := "%s · %s per tile" % [road.display_name, StockpileService.describe(road.cost)]
	_make_button(text).pressed.connect(road_selected.emit.bind(road))


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_NONE
	_buttons.add_child(button)
	return button
