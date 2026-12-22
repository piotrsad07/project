class_name HomeChoices
extends RefCounted
## What the player can pick when choosing homes (see SetHomeCommand). No nodes.


## Every other finished house for this settler: {"house", "swap_with": null} where a bed is
## free, else one {"house", "swap_with": resident} per resident of the same age group.
static func for_worker(state: GameState, system: WorkerSystem, worker: Worker) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for house in state.buildings:
		if house == worker.home or not house.type.is_house() or house.is_under_construction():
			continue
		if system.has_free_bed(house, worker.is_child()):
			result.append({"house": house, "swap_with": null})
			continue
		for resident in system.workers_of(house):
			if resident.is_child() == worker.is_child():
				result.append({"house": house, "swap_with": resident})
	return result


## Everyone who could move into a free bed of this house, by name.
static func movers_into(system: WorkerSystem, house: PlacedBuilding) -> Array[Worker]:
	var result: Array[Worker] = system.workers.filter(func(worker: Worker) -> bool:
		return worker.home != house and system.has_free_bed(house, worker.is_child()))
	result.sort_custom(func(a: Worker, b: Worker) -> bool: return a.display_name.naturalnocasecmp_to(b.display_name) < 0)
	return result


## "Anna Miller stays: no free child bed there." ("" when every child came along).
static func children_left_text(children: Array[Worker]) -> String:
	var lines: PackedStringArray = []
	for child in children:
		lines.append("%s stays: no free child bed there." % child.display_name)
	return " ".join(lines)
