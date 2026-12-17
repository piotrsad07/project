class_name RoadDef
extends Resource
## One kind of road. Make a new .tres file to add one (e.g. a stone road).

## Short unique name used in code and saves, e.g. "dirt_road".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## Cost of one step along this road. 1 is the cheapest allowed (see TerrainDef).
@export_range(1.0, 100.0) var movement_cost: float = 1.0
## Colour of the flat road tile.
@export var color: Color = Color(0.55, 0.42, 0.28)

@export_group("Cost")
## What one road tile costs to build, e.g. wood -> 1.
@export var cost: Dictionary[ResourceDef, int] = {}
