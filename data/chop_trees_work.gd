class_name ChopTreesWork
extends WorkBehaviour
## Woodcutting: fetch more from the worker's own log pile (when the building has room), else
## chop the nearest free tree within the building's work_radius (ChopTreeTask, then
## FetchLogsTask). With no tree in range the worker stays inside and the building's status
## shows `no_trees_status`.

## Shown above the building when no tree is in range.
@export var no_trees_status: String = "No trees"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	_check_pile_door(worker, context)
	if worker.log_pile != null:
		if not worker.log_pile.storage.is_empty():
			return next_task_while_stopped(worker, context)
		_remove_empty_pile(worker, context.state)
	if building.type.output != null and building.storage.free_space(building.type.output) <= 0:
		return null   # full: wait until haulers have taken some wood away
	var found := context.trees.find_nearest(building, worker.tile)
	if found.is_empty():
		building.set_status("" if context.trees.all_claimed(building) else no_trees_status)
		worker.state_changed.emit()   # its label says it is idle
		return null
	building.set_status("")
	context.trees.reserve(found["cell"], worker)
	return ChopTreeTask.new(found["cell"], found["path"], context.trees, context.service)


## Logs already cut are still brought in while the building is stopped.
func next_task_while_stopped(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	_check_pile_door(worker, context)
	if worker.log_pile == null:
		return null
	if worker.log_pile.storage.is_empty():
		_remove_empty_pile(worker, context.state)
		return null
	return FetchLogsTask.new(context.service) if _room_for_pile(worker) > 0 else null


func _check_pile_door(worker: Worker, context: WorkplaceSystem) -> void:
	if worker.log_pile != null and not context.trees.open_pile_door(worker.log_pile, worker.tile):
		_abandon_pile(worker)   # no side of it can be reached: carry on with the next tree


## The woodcutter's pile is empty: it lets go of it and the pile disappears.
func _remove_empty_pile(worker: Worker, state: GameState) -> void:
	var pile := worker.log_pile
	worker.log_pile = null
	pile.release_owner()
	if state.buildings.has(pile):
		state.remove_building(pile)


## The woodcutter gives up a pile it can't walk to; it becomes an ordinary pile for haulers.
func _abandon_pile(worker: Worker) -> void:
	worker.log_pile.release_owner()
	worker.log_pile = null


## Room in the workplace for the pile's goods (0 if none).
func _room_for_pile(worker: Worker) -> int:
	var resources := worker.log_pile.storage.resources_inside()
	if resources.is_empty():
		return 0
	return worker.workplace.storage.free_space(resources[0])


func count_left(cells: Array[Vector2i], context: WorkplaceSystem) -> String:
	return counted(nodes_in(cells, context.trees), "tree", "trees")
