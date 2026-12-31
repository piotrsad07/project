class_name RetreatCommand
extends Command
## Give up a raid: the raiders take their fill and nobody gets hurt.

var _system: WorkerSystem


func _init(system: WorkerSystem) -> void:
	_system = system


func is_valid(_state: GameState) -> bool:
	return _system.combat.is_fighting() and _system.combat.battle.is_raid()


func apply(_state: GameState) -> void:
	_system.combat.retreat()
