class_name BushService
extends HarvestNodeService
## The berry bushes on the map, for foragers: which tiles hold a full bush (TerrainDef.bush;
## empty bushes are ignored). The search and the claims (one picker per bush) come from
## HarvestNodeService. Picking turns the bush into an empty one; TileGrowthService makes it
## full again after its regrow_game_hours.


## The full bush on this tile, or null if there is none.
func bush_at(cell: Vector2i) -> BushDef:
	if not _state.is_on_map(cell):
		return null
	var terrain := _service.terrain_catalog().find(_state.map.get_tile(cell.x, cell.y))
	return terrain.bush if terrain != null else null


func holds(cell: Vector2i) -> bool:
	return bush_at(cell) != null


func is_node(cell: Vector2i) -> bool:
	return bush_at(cell) != null


## A forager is busy with a bush while walking to it or picking it.
func is_claim_active(worker: Worker, cell: Vector2i) -> bool:
	var busy := worker.state == Worker.State.TO_BUSH or worker.state == Worker.State.PICKING
	return busy and worker.bush_cell == cell


## Full bushes inside a building's work area that nobody has claimed.
func free_bushes_in_range(building: PlacedBuilding) -> Array[Vector2i]:
	return free_in_range(building)


## Picks a bush: it becomes an empty bush (its regrowth timer starts by itself) and the claim
## ends. Returns the bush's definition (null if the tile held no full bush).
func pick(cell: Vector2i) -> BushDef:
	var bush := bush_at(cell)
	if bush == null:
		return null
	_reserved.erase(cell)
	_state.set_tile(cell, bush.empty_tile)
	return bush
