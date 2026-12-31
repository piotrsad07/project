class_name MarchCommand
extends Command
## "Walk to this spot and stay there." Grown settlers who can get there set off and line up;
## children and elders stay.

var _system: WorkerSystem
var workers: Array[Worker]
var target: Vector2i
## How many set off (after apply).
var sent: int = 0


func _init(system: WorkerSystem, marching: Array[Worker], to: Vector2i) -> void:
	_system = system
	workers = marching
	target = to


func is_valid(state: GameState) -> bool:
	return state.map.rect().has_point(target) and workers.any(func(worker: Worker) -> bool: return worker.can_march())


func apply(_state: GameState) -> void:
	sent = _system.march(workers, target)
