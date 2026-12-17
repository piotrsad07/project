class_name TreeDef
extends Resource
## A kind of tree that woodcutters can chop. A TerrainDef points to it (see TerrainDef.tree).
## Chopping turns the tree tile into `stump_tile` and leaves a pile of `wood_amount` logs on it.

## Name shown to the player.
@export var display_name: String = "Tree"
## What chopping gives (wood).
@export var yields: ResourceDef
## How much of it one tree gives.
@export var wood_amount: int = 15
## Seconds a woodcutter needs to chop one tree down.
@export var chop_time_seconds: float = 6.0
## The tile left behind after chopping (walkable).
@export var stump_tile: MapData.Tile = MapData.Tile.STUMP
## The pile the logs lie in (a take-only pile, see BuildingDef.is_pile).
@export var pile_type: BuildingDef
