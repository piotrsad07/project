class_name ForwardHourCommand
extends Command
## "While paused, play one game hour." The game stays paused (see GameClock.forward_hour).


func is_valid(state: GameState) -> bool:
	return state.clock.paused and not state.clock.is_forwarding()


func apply(state: GameState) -> void:
	state.clock.forward_hour()
