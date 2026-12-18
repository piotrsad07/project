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


## Pathfinding weight of this tile: lower = preferred.
func weight() -> float:
	return 1.0 / speed_multiplier
