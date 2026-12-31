class_name SetBattleOrderCommand
extends Command
## Sets whether settlers hold or charge, and how they stand. Those already posted line up
## again in the new formation.

var _system: WorkerSystem
var workers: Array[Worker]
var charge: bool
var formation: StringName


func _init(system: WorkerSystem, chosen: Array[Worker], charging: bool, standing: StringName) -> void:
	_system = system
	workers = chosen
	charge = charging
	formation = standing


func is_valid(_state: GameState) -> bool:
	return workers.any(func(worker: Worker) -> bool: return worker.can_march())


func apply(_state: GameState) -> void:
	var moved: Array[Worker] = []
	for worker in workers:
		if not worker.can_march():
			continue
		if worker.formation != formation and worker.has_post():
			moved.append(worker)
		worker.formation = formation
		worker.charge = charge
		worker.state_changed.emit()
	if not moved.is_empty():
		_system.march(moved, moved[0].post)
