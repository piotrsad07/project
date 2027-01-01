class_name RansomCommand
extends Command
## Buy back the settler the raiders carried off.

var _system: WorkerSystem


func _init(system: WorkerSystem) -> void:
	_system = system


func is_valid(state: GameState) -> bool:
	return state.saga.captive != null and state.treasury.can_pay(_system.raid_story.def.ransom)


func apply(state: GameState) -> void:
	state.treasury.pay(_system.raid_story.def.ransom)
	_system.raid_story.bring_home("%s was ransomed and is home")
