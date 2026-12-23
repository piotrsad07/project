class_name UndoPlacementCommand
extends Command
## "Take back the last thing I put on the map." Only valid while it is still there (see
## PlacementHistory). Everything it cost comes back. How long the player is offered this is
## up to the UI (GameRulesDef.undo_seconds), so a recorded game replays the same at any speed.


func is_valid(state: GameState) -> bool:
	return state.history.problem(state) == ""


func apply(state: GameState) -> void:
	state.history.undo(state)
