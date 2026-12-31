class_name RecruitPrisonerCommand
extends Command
## "Recruit" at the Lockup: a talked-round prisoner becomes a settler. Needs a free adult bed.

var _system: WorkerSystem
var index: int


func _init(system: WorkerSystem, prisoner: int) -> void:
	_system = system
	index = prisoner


func is_valid(_state: GameState) -> bool:
	return _system.camps.can_recruit(index)


func apply(_state: GameState) -> void:
	_system.camps.recruit(index)
