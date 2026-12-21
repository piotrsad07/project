class_name StoneService
extends HarvestNodeService
## The mineable deposits on the map, for quarry workers: which tiles hold a visible deposit
## (TerrainDef.deposit; deposits hidden until researched are ignored). The search and the
## claims (one miner per tile) come from HarvestNodeService. Mining turns the tile into the
## deposit's depleted_tile (plain ground).


## The visible deposit on this tile, or null if there is none.
func deposit_at(cell: Vector2i) -> DepositDef:
	if not _state.is_on_map(cell):
		return null
	var terrain := _service.terrain_catalog().find(_state.map.get_tile(cell.x, cell.y))
	if terrain == null or terrain.deposit == null or terrain.deposit.hidden_until_researched:
		return null
	return terrain.deposit


func is_node(cell: Vector2i) -> bool:
	return deposit_at(cell) != null


## A miner is busy with a tile while walking to it or mining it.
func is_claim_active(worker: Worker, cell: Vector2i) -> bool:
	var busy := worker.state == Worker.State.TO_ROCK or worker.state == Worker.State.MINING
	return busy and worker.rock_cell == cell


## Mines a tile out: it becomes plain ground and the claim ends. Returns the deposit
## (null if the tile held none).
func mine(cell: Vector2i) -> DepositDef:
	var deposit := deposit_at(cell)
	if deposit == null:
		return null
	_reserved.erase(cell)
	_state.set_tile(cell, deposit.depleted_tile)
	return deposit
