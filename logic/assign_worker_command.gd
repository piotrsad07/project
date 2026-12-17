class_name AssignWorkerCommand
extends Command
## "Give this worker a permanent job in this building."
## Valid if the building is finished, has worker slots and one of them is free, and the worker
## doesn't already work there. A worker who works somewhere else moves to the new building.
## The worker drops any haul or build job, walks to the building and works inside it, taking on
## the building's profession (e.g. woodcutter). It no longer takes haul or build jobs.

var worker: Worker
var building: PlacedBuilding


func _init(assigned_worker: Worker, workplace: PlacedBuilding) -> void:
	worker = assigned_worker
	building = workplace


func is_valid(state: GameState) -> bool:
	return state.can_assign_worker(worker, building)


func apply(state: GameState) -> void:
	state.assign_worker(worker, building)
