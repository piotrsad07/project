class_name GoodsHolders
extends RefCounted
## Where one good is right now. No nodes.


## Buildings and piles with the good inside. Construction sites don't count: theirs is spent.
static func buildings(state: GameState, good: ResourceDef) -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	for building in state.buildings:
		if not building.is_under_construction() and building.storage != null and building.storage.get_amount(good) > 0:
			result.append(building)
	return result


## Settlers carrying the good.
static func carriers(workers: Array[Worker], good: ResourceDef) -> Array[Worker]:
	var result: Array[Worker] = []
	result.assign(workers.filter(func(worker: Worker) -> bool:
		return worker.carried_resource == good and worker.carried_amount > 0))
	return result
