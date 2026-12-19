class_name TogglePauseCommand
extends Command
## "Pause the game, or carry on if it is paused." Always valid. While paused, game time stands
## still and nothing in the simulation moves.


func is_valid(_state: GameState) -> bool:
	return true


func apply(state: GameState) -> void:
	state.clock.set_paused(not state.clock.paused)
