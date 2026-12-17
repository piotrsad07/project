class_name TerrainCatalog
extends Resource
## The movement rules for every kind of map tile. Pathfinding reads this list.

@export var terrains: Array[TerrainDef] = []


## The definition for a tile kind, or null if the list has none.
func find(tile: MapData.Tile) -> TerrainDef:
	for terrain in terrains:
		if terrain.tile == tile:
			return terrain
	return null
