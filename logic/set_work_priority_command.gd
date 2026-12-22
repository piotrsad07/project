class_name SetWorkPriorityCommand
extends Command
## "Set how much this settler cares about one kind of helping out."
## Valid for a grown settler and a level from WorkPriorities.OFF to the highest one.
## Work already under way is finished first.

var worker: Worker
var kind: WorkPriorities.Kind
var level: int


func _init(changed_worker: Worker, work: WorkPriorities.Kind, new_level: int) -> void:
	worker = changed_worker
	kind = work
	level = new_level


func is_valid(_state: GameState) -> bool:
	return worker != null and not worker.is_child() \
			and level >= WorkPriorities.OFF and level <= WorkPriorities.DEF.levels


func apply(_state: GameState) -> void:
	worker.set_priority(kind, level)
