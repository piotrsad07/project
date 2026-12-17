class_name UnassignWorkerCommand
extends Command
## "Take this worker off their job." Valid if the worker works somewhere.
## The worker leaves the building, becomes a hauler/builder again and takes haul and build jobs.

var worker: Worker


func _init(assigned_worker: Worker) -> void:
	worker = assigned_worker


func is_valid(state: GameState) -> bool:
	return worker != null and state.workplace_of(worker) != null


func apply(state: GameState) -> void:
	state.unassign_worker(worker)
