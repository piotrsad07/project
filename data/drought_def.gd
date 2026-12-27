class_name DroughtDef
extends Resource
## Dry summers. In some summers, field tiles away from water grow slowly unless a ditch brings
## water to them (a road type with `carries_water`, dug from the river). Rain waters every field
## for that day. Worked out from the year number, so saves need nothing extra. See Drought. The
## one file is data/drought.tres.

## The season that can be dry (compared by id).
@export var season_id: StringName = &"summer"
## The first year it can happen.
@export_range(1, 20) var first_year: int = 2
## Chance that such a year's season is dry.
@export_range(0.0, 1.0) var chance: float = 0.4
## Growth speed of a thirsty tile.
@export_range(0.0, 1.0) var thirsty_growth: float = 0.35
## A tile is watered within this many tiles of water or of a filled ditch.
@export_range(0, 10) var water_reach: int = 2
