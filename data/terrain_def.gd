class_name TerrainDef
extends Resource
## How units move over one kind of map tile (grass, trees, stone, water).
## One .tres file per tile kind, listed in data/terrain_catalog.tres.

## Which map tile this describes.
@export var tile: MapData.Tile = MapData.Tile.GRASS
## Name shown to the player.
@export var display_name: String = ""
## False = solid: nothing can walk through this tile.
@export var walkable: bool = true
## Walking speed on this tile compared with grass (grass = 1.0, 0.5 = half speed).
## The pathfinding weight is worked out from this as 1 / speed_multiplier.
@export_range(0.1, 10.0) var speed_multiplier: float = 1.0
## The tree that grows here, if woodcutters can chop this tile (leave empty for none).
@export var tree: TreeDef
## Only on sapling tiles: the tree this young sapling grows into (leave empty for none).
## Saplings have no `tree`, so woodcutters leave them alone.
@export var sapling_of: TreeDef
## The bush on this tile, if foragers can pick it (the full bush; leave empty for none).
@export var bush: BushDef
## Only on empty-bush tiles: the bush that regrows here. Empty bushes have no `bush`,
## so foragers leave them alone.
@export var regrows_of: BushDef
## The deposit on this tile, if quarry workers can mine it (stone; leave empty for none).
@export var deposit: DepositDef


## Seconds this tile needs to turn into something else (sapling -> tree, empty bush ->
## full bush), or -1.0 if it stays as it is. `seconds_per_game_hour` converts bush hours.
func growth_seconds(seconds_per_game_hour: float) -> float:
	if sapling_of != null:
		return sapling_of.grow_time_seconds
	if regrows_of != null:
		return regrows_of.regrow_game_hours * seconds_per_game_hour
	return -1.0


## The tile this one turns into once grown (see growth_seconds), or -1 if none.
func grown_tile() -> int:
	if sapling_of != null:
		return sapling_of.planted_tile
	if regrows_of != null:
		return regrows_of.full_tile
	return -1


## Pathfinding weight of this tile: lower = preferred.
func weight() -> float:
	return 1.0 / speed_multiplier
