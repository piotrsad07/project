class_name RenameSettlerCommand
extends Command
## "Call this settler by another name." An earned name stays. The surname may be empty.

const MAX_LENGTH := 16

var system: WorkerSystem
var worker: Worker
var first_name: String
var surname: String


func _init(worker_system: WorkerSystem, settler: Worker, new_first_name: String, new_surname: String) -> void:
	system = worker_system
	worker = settler
	first_name = new_first_name.strip_edges().left(MAX_LENGTH)
	surname = new_surname.strip_edges().left(MAX_LENGTH)


func is_valid(_state: GameState) -> bool:
	return system.workers.has(worker) and not first_name.is_empty()


func apply(_state: GameState) -> void:
	system.family.change_name(worker, first_name, surname, worker.epithet)
