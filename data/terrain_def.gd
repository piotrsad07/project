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
## How expensive one step onto this tile is. 1 is the cheapest allowed
## (a road), so keep every cost at 1 or above or paths can come out wrong.
@export_range(1.0, 100.0) var movement_cost: float = 2.0
