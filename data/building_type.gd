class_name BuildingType
extends Resource
## Describes one kind of building. Make a new .tres file to add a building type.

## Short unique name used in code and saves, e.g. "house".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## How many tiles the building covers (x = across, y = down the map).
@export var footprint: Vector2i = Vector2i(1, 1)
## Height of the placeholder box in metres.
@export var height: float = 1.5
## Colour of the placeholder box.
@export var color: Color = Color(0.8, 0.7, 0.5)

@export_group("Cost")
@export var wood_cost: int = 0
@export var stone_cost: int = 0
@export var food_cost: int = 0
