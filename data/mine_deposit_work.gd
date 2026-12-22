class_name MineDepositWork
extends WorkBehaviour
## Quarry and pit work: the worker claims the nearest free deposit tile of `material` (stone,
## clay, sand) of its materials in the building's work area and mines it (MineDepositTask), then carries the goods
## straight home (no pile). With none in the area the worker stays inside and the building's
## status shows `no_deposit_status`.

## The only material this building takes (stone for the quarry). Unused when `materials` is set.
@export var material: ResourceDef
## Several materials (the pit: clay and sand): the tile cheapest to walk to wins.
@export var materials: Array[ResourceDef] = []
## Shown above the building when no deposit is in the work area.
@export var no_deposit_status: String = "No stone"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var wanted := materials.duplicate()
	if wanted.is_empty():
		wanted = [material]
	var in_range := false
	var best := {}
	var best_cost := INF
	var deposits: DepositService
	for item in wanted:
		var service := context.deposits_for(item)
		var found := service.find_nearest(building, worker.tile)
		if found.is_empty():
			continue
		in_range = true
		var deposit := service.deposit_at(found["cell"])
		if context.state.orders.is_limit_reached(deposit.yields):
			continue   # the other material may still be wanted
		if building.storage.free_space(deposit.yields) < mini(deposit.amount, worker.carry_capacity()):
			continue   # no room for this one: another material may still fit
		var cost := context.service.path_cost(found["path"])
		if cost < best_cost:
			best_cost = cost
			best = found
			deposits = service
	building.set_status("" if in_range else no_deposit_status)
	if not in_range:
		worker.state_changed.emit()   # its label says it is idle
	if best.is_empty():
		return null   # nothing to dig, or full: wait until haulers have taken some away
	deposits.reserve(best["cell"], worker)
	return MineDepositTask.new(best["cell"], best["path"], deposits, context.service)


## "34 stone tiles", or "12 clay tiles, 5 sand tiles".
func count_left(cells: Array[Vector2i], context: WorkplaceSystem) -> String:
	var wanted := materials.duplicate()
	if wanted.is_empty():
		wanted = [material]
	var parts: PackedStringArray = []
	for item: ResourceDef in wanted:
		var word := item.display_name.to_lower()
		var amount := nodes_in(cells, context.deposits_for(item))
		parts.append(counted(amount, "%s tile" % word, "%s tiles" % word))
	return ", ".join(parts)
