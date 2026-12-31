class_name ReleasePrisonerCommand
extends Command
## "Release" at the Lockup: the prisoner walks free, and the leader remembers it.

var _system: WorkerSystem
var index: int


func _init(system: WorkerSystem, prisoner: int) -> void:
	_system = system
	index = prisoner


func is_valid(state: GameState) -> bool:
	return index >= 0 and index < state.bandits.prisoners.size()


func apply(_state: GameState) -> void:
	_system.camps.release(index)
