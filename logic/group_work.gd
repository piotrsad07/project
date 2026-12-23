class_name GroupWork
extends RefCounted
## "Put to work at...": fills a workplace's free places with members of a group, the best at
## that work first (WorkerRanking). Each one is an ordinary AssignWorkerCommand.


## Returns how many got a place.
static func put_to_work(state: GameState, members: Array[Worker], building: PlacedBuilding) -> int:
	var count := 0
	for worker in WorkerRanking.candidates(state, members, building):
		if state.execute(AssignWorkerCommand.new(worker, building)):
			count += 1
	return count


## The line the player reads afterwards.
static func summary(state: GameState, members: Array[Worker], building: PlacedBuilding, added: int) -> String:
	var place := building.display_name
	if building.is_under_construction():
		return "%s is not built yet" % place
	if building.type.worker_slots <= 0:
		return "Nobody works at %s" % place
	var there := members.filter(func(worker: Worker) -> bool: return state.workplace_of(worker) == building).size()
	if there == members.size():
		return "All %d now work at %s" % [there, place] if added > 0 else "They already work at %s" % place
	if added > 0:
		return "%d of %d now work at %s" % [there, members.size(), place]
	if state.free_slots(building) == 0:
		return "No free place at %s" % place
	return "Nobody else in the group can work at %s" % place
