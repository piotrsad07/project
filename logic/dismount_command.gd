class_name DismountCommand
extends Command
## "This settler gives their horse back and walks."

var worker: Worker


func _init(rider: Worker) -> void:
	worker = rider


func is_valid(_state: GameState) -> bool:
	return worker != null and worker.mount != null


func apply(_state: GameState) -> void:
	worker.mount.herd.remove_rider(worker)
