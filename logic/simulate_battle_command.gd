class_name SimulateBattleCommand
extends Command
## Settle the fight at once instead of playing it out.

var _system: WorkerSystem


func _init(system: WorkerSystem) -> void:
	_system = system


func is_valid(_state: GameState) -> bool:
	return _system.combat.is_fighting()


func apply(_state: GameState) -> void:
	_system.combat.simulate_now()
