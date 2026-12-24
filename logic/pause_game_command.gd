class_name PauseGameCommand
extends Command
## "Pause the game" (never unpauses). Used when a goal or a ticked event pauses the game, so
## that an action recording plays back the same whatever the settings say.


func is_valid(state: GameState) -> bool:
	return not state.clock.paused


func apply(state: GameState) -> void:
	state.clock.set_paused(true)
