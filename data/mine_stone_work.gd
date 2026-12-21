class_name MineStoneWork
extends WorkBehaviour
## Quarry work: the worker claims the nearest free stone tile in the building's work area and
## mines it (MineStoneTask), then carries the stone straight home (no pile). With no stone in
## the area the worker stays inside and the building's status shows `no_stone_status`.

## Shown above the building when no stone is in the work area.
@export var no_stone_status: String = "No stone"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var found := context.stone.find_nearest(building, worker.tile)
	if found.is_empty():
		building.set_status(no_stone_status)
		worker.state_changed.emit()   # its label says it is idle
		return null
	building.set_status("")
	var deposit := context.stone.deposit_at(found["cell"])
	var needed := mini(deposit.amount, worker.carry_capacity())
	if building.storage.free_space(deposit.yields) < needed:
		return null   # full: wait until haulers have taken some stone away
	context.stone.reserve(found["cell"], worker)
	return MineStoneTask.new(found["cell"], found["path"], context.stone, context.service)
