class_name WelcomeStrangerCommand
extends Command
## "Let the waiting stranger in." Needs a free adult bed: the one at the door they wait at,
## or else any other.

var _system: WorkerSystem


func _init(system: WorkerSystem) -> void:
	_system = system


func is_valid(state: GameState) -> bool:
	return state.stranger != null and _system.house_for_newcomer(state.stranger.person.home) != null


func apply(state: GameState) -> void:
	var person := state.stranger.person
	var house := _system.house_for_newcomer(person.home)
	state.stranger = null
	_system.take_in(person, house)
	state.stranger_changed.emit()
	state.stranger_welcomed.emit(person)
