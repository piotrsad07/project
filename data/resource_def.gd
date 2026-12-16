class_name ResourceDef
extends Resource
## One kind of resource (wood, stone, food...). Make a new .tres file to add one,
## then add it to data/resource_catalog.tres so the game knows about it.

## Short unique name used in code and saves, e.g. "wood".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## Colour for UI.
@export var color: Color = Color.WHITE
