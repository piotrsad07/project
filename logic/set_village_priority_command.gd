class_name SetVillagePriorityCommand
extends Command
## "Set one kind of helping out for everyone." Every settler gets the level, also over a
## level set for one of them, and newcomers start with it.

var kind: WorkPriorities.Kind
var level: int
var _system: WorkerSystem


func _init(system: WorkerSystem, work: WorkPriorities.Kind, new_level: int) -> void:
	_system = system
	kind = work
	level = new_level


func is_valid(_state: GameState) -> bool:
	return level >= WorkPriorities.OFF and level <= WorkPriorities.DEF.levels


func apply(state: GameState) -> void:
	state.village_orders.priorities[kind] = level
	for worker in _system.workers:
		worker.set_priority(kind, level)
	state.work_orders_changed.emit()
