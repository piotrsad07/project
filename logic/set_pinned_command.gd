class_name SetPinnedCommand
extends Command
## Pins a settler to the top of the settler list, or unpins them.

var worker: Worker
var pinned: bool

var _system: WorkerSystem


func _init(system: WorkerSystem, settler: Worker, pin: bool) -> void:
	_system = system
	worker = settler
	pinned = pin


func is_valid(_state: GameState) -> bool:
	return worker != null and _system.workers.has(worker) and worker.pinned != pinned


func apply(_state: GameState) -> void:
	worker.pinned = pinned
