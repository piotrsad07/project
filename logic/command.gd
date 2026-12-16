class_name Command
extends RefCounted
## Base class for every player action. A command describes what the player
## wants to do; GameState.execute() checks it and then applies it.


## True if this command is allowed in the given state. Must not change anything.
func is_valid(_state: GameState) -> bool:
	return false


## Changes the state. Only called after is_valid() returned true.
func apply(_state: GameState) -> void:
	pass
