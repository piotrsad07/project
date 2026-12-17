class_name StartSettings
extends Resource
## What the player has when a new game starts: resource -> amount.

@export var starting_amounts: Dictionary[ResourceDef, int] = {}

## The pile of goods the game starts with (placed near the middle of the map, free of charge).
## The starting amounts are put inside it. Piles count as resources, and workers carry
## its goods into the first warehouse you build.
@export var starting_pile: BuildingDef
