class_name MineDepositWork
extends WorkBehaviour
## Quarry and pit work: the worker claims the nearest free deposit tile of `material` (stone,
## clay, sand) in the building's work area and mines it (MineDepositTask), then carries the goods
## straight home (no pile). With none in the area the worker stays inside and the building's
## status shows `no_deposit_status`.

## The only material this building takes (stone for the quarry, clay for the clay pit...).
@export var material: ResourceDef
## Shown above the building when no deposit is in the work area.
@export var no_deposit_status: String = "No stone"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var deposits := context.deposits_for(material)
	var found := deposits.find_nearest(building, worker.tile)
	if found.is_empty():
		building.set_status(no_deposit_status)
		worker.state_changed.emit()   # its label says it is idle
		return null
	building.set_status("")
	var deposit := deposits.deposit_at(found["cell"])
	var needed := mini(deposit.amount, worker.carry_capacity())
	if building.storage.free_space(deposit.yields) < needed:
		return null   # full: wait until haulers have taken some away
	deposits.reserve(found["cell"], worker)
	return MineDepositTask.new(found["cell"], found["path"], deposits, context.service)
