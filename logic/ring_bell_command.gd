class_name RingBellCommand
extends Command
## "Ring the warning bell", or give the all clear if it is ringing.

var _system: WorkerSystem


func _init(system: WorkerSystem) -> void:
	_system = system


func is_valid(_state: GameState) -> bool:
	return _system.raids.alarm or _system.raids.bell() != null


func apply(_state: GameState) -> void:
	if _system.raids.alarm:
		_system.raids.all_clear()
	else:
		_system.raids.ring()
