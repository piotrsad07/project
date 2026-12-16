class_name BuildPanel
extends PanelContainer
## Small panel with one button per building type, showing size and cost.

## Sent when the player clicks a building button.
signal building_selected(type: BuildingType)

## Which buildings appear in the panel. Add more .tres files here in the Inspector.
@export var building_types: Array[BuildingType] = []

@onready var _buttons: VBoxContainer = $Margin/Buttons


func _ready() -> void:
	for type in building_types:
		_add_button(type)


## Text such as "50 wood, 20 stone" (or "free").
static func cost_text(cost: Dictionary[int, int]) -> String:
	var parts: PackedStringArray = []
	for kind in cost:
		parts.append("%d %s" % [cost[kind], ResourceStock.kind_name(kind)])
	return ", ".join(parts) if not parts.is_empty() else "free"


func _add_button(type: BuildingType) -> void:
	var button := Button.new()
	button.text = "%s %dx%d · %s" % [type.display_name, type.footprint.x, type.footprint.y,
		cost_text(ResourceStock.cost_of(type))]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(building_selected.emit.bind(type))
	_buttons.add_child(button)
