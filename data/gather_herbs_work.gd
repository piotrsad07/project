class_name GatherHerbsWork
extends WorkBehaviour
## The healer's work: walk to the nearest tree in the work area, gather herbs beside it
## (GatherHerbsTask) and carry them home. The tree stays. Nothing grows in a season whose
## growth_multiplier is 0 (winter), so herbs have to be stocked up before.

@export var herbs: ResourceDef
@export_range(1, 100) var herbs_per_trip: int = 2
## Seconds of work beside the tree for one trip.
@export_range(0.1, 600.0) var gather_time_seconds: float = 6.0
@export var no_trees_status: String = "No trees"
@export var winter_status: String = "No herbs in winter"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var season := context.state.clock.season()
	if season != null and season.growth_multiplier <= 0.0:
		return _wait(worker, winter_status)
	var found := context.trees.find_nearest(building, worker.tile)
	if found.is_empty():
		return _wait(worker, no_trees_status)
	building.set_status("")
	if building.storage.free_space(herbs) < mini(herbs_per_trip, worker.carry_capacity()):
		return null   # full: wait until herbs are used or hauled away
	return GatherHerbsTask.new(self, found["cell"], found["path"], context.service)


## Stays inside and says why.
func _wait(worker: Worker, status: String) -> WorkerTask:
	worker.workplace.set_status(status)
	worker.state_changed.emit()
	return null


func count_left(cells: Array[Vector2i], context: WorkplaceSystem) -> String:
	return counted(nodes_in(cells, context.trees), "tree", "trees")
