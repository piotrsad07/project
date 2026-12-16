class_name BuildPanel
extends PanelContainer
## Small panel with one button per building type.

## Sent when the player clicks a building button.
signal building_selected(type: BuildingType)

## Which buildings appear in the panel. Add more .tres files here in the Inspector.
@export var building_types: Array[BuildingType] = []

@onready var _buttons: VBoxContainer = $Margin/Buttons


func _ready() -> void:
	for type in building_types:
		_add_button(type)


func _add_button(type: BuildingType) -> void:
	var button := Button.new()
	button.text = "%s (%dx%d)" % [type.display_name, type.footprint.x, type.footprint.y]
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(building_selected.emit.bind(type))
	_buttons.add_child(button)
