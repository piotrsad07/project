class_name BrowseOrder
extends RefCounted
## Which settler or building comes next: for the arrows on the side panels and the
## "next idle settler" key. Only reads the game; choosing and showing is up to the caller.


## The settler `step` places after `current` in village order (the order they arrived),
## going round at the ends. Null with nobody.
static func next_worker(workers: Array[Worker], current: Worker, step: int) -> Worker:
	if workers.is_empty():
		return null
	var at := workers.find(current)
	if at < 0:
		return workers[0]
	return workers[posmod(at + step, workers.size())]


## The same for buildings and sites (not piles): all of one type together, types in the order
## they were first built.
static func next_building(buildings: Array[PlacedBuilding], current: PlacedBuilding, step: int) -> PlacedBuilding:
	var grouped := by_type(buildings)
	if grouped.is_empty():
		return null
	var at := grouped.find(current)
	if at < 0:
		return grouped[0]
	return grouped[posmod(at + step, grouped.size())]


## The buildings without piles, grouped by type.
static func by_type(buildings: Array[PlacedBuilding]) -> Array[PlacedBuilding]:
	var groups: Dictionary[BuildingDef, Array] = {}
	for building in buildings:
		if building.type.is_pile or building.upgrade_of != null:
			continue   # an upgrade stands on its own building, so it can't be chosen
		if not groups.has(building.type):
			groups[building.type] = []
		groups[building.type].append(building)
	var result: Array[PlacedBuilding] = []
	for type in groups:
		result.append_array(groups[type])
	return result


## A grown settler (not an elder) with no job who is standing around.
static func is_idle(worker: Worker) -> bool:
	return worker.state == Worker.State.IDLE and worker.workplace == null and worker.hero == &"" \
		and not worker.is_child() and not worker.is_elder()


## The first idle settler after `current` (which may itself be the only one), or null.
static func next_idle(workers: Array[Worker], current: Worker) -> Worker:
	var start := workers.find(current)
	for offset in range(1, workers.size() + 1):
		var worker := workers[posmod(start + offset, workers.size())]
		if is_idle(worker):
			return worker
	return null
