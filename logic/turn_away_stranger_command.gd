class_name TurnAwayStrangerCommand
extends Command
## "Turn the waiting stranger away." Costs nothing.


func is_valid(state: GameState) -> bool:
	return state.stranger != null


func apply(state: GameState) -> void:
	state.end_stranger(true)
