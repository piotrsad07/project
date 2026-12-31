class_name ReleasePostCommand
extends Command
## "Back to your normal life": posted settlers leave their spot and go back to work.

var workers: Array[Worker]


func _init(posted: Array[Worker]) -> void:
	workers = posted


func is_valid(_state: GameState) -> bool:
	return workers.any(func(worker: Worker) -> bool: return worker.has_post())


func apply(_state: GameState) -> void:
	for worker in workers:
		if worker.has_post():
			worker.release_post()
