class_name PathWearStage
extends Resource
## One look-and-speed step of a worn path (e.g. "Trampled"). Used inside a PathWearDef.

## Name shown to the player and in the debug view.
@export var display_name: String = ""
## How many footsteps a tile needs to reach this stage.
@export_range(0.0, 10000.0) var threshold: float = 0.0
## How much faster units walk on a tile at this stage than on plain grass (1.04 = 4% faster).
## The pathfinding weight is worked out from this as 1 / speed_multiplier.
@export_range(0.1, 10.0) var speed_multiplier: float = 1.0
## Colour laid over the tile at this stage (fully transparent = no overlay).
@export var tint: Color = Color(0, 0, 0, 0)


## Pathfinding weight of a tile at this stage: lower = preferred.
func weight() -> float:
	return 1.0 / speed_multiplier
