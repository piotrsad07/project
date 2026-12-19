class_name GatherBerriesWork
extends WorkBehaviour
## Foraging: the worker claims the nearest free full berry bush in the building's work area
## and picks it (PickBerriesTask), then carries the berries home. With no full bush in the
## area the worker stays inside and the building's status shows `no_bushes_status`.

## Shown above the building when no full bush is in the work area.
@export var no_bushes_status: String = "No berries"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var found := context.bushes.find_nearest(building, worker.tile)
	if found.is_empty():
		building.set_status(no_bushes_status)
		worker.state_changed.emit()   # its label says it is idle
		return null
	building.set_status("")
	var bush := context.bushes.bush_at(found["cell"])
	var needed := mini(bush.berries_per_harvest, worker.type.carry_capacity)
	if building.storage.free_space(bush.yields) < needed:
		return null   # full: wait until haulers have taken some berries away
	context.bushes.reserve(found["cell"], worker)
	return PickBerriesTask.new(found["cell"], found["path"], context.bushes, context.service)
