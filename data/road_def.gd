class_name RoadDef
extends Resource
## One kind of road. Make a new .tres file to add one (e.g. a stone road).

## Short unique name used in code and saves, e.g. "dirt_road".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## How much faster units walk on this road than on grass (1.12 = 12% faster).
## The pathfinding weight is worked out from this as 1 / speed_multiplier.
@export_range(0.1, 10.0) var speed_multiplier: float = 1.12
## Colour of the flat road tile.
@export var color: Color = Color(0.55, 0.42, 0.28)
## Short text for the build menu details.
@export_multiline var description: String = ""

## True for a bridge: it is laid on water (and only there).
@export var on_water: bool = false

## True for a ditch: joined to water, it waters the fields beside it in a dry summer.
@export var carries_water: bool = false

## Laid only over this other road, which it replaces (restoring the old road). Empty = not.
@export var replaces: StringName = &""
## May also be laid over this road, paving it (a stone road over a dirt road). Empty = not.
@export var also_over: StringName = &""
## False for roads the player can't lay (the broken old road).
@export var in_build_menu: bool = true

@export_group("Cost")
## What one road tile costs to build, e.g. wood -> 1.
@export var cost: Dictionary[ResourceDef, int] = {}


## Pathfinding weight of a tile with this road: lower = preferred.
func weight() -> float:
	return 1.0 / speed_multiplier
