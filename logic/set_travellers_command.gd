class_name SetTravellersCommand
extends Command
## "Turn travellers away" (or let them in again): no traders, guests or strangers, and no
## plague walks in with them.

var closed: bool


func _init(close: bool) -> void:
	closed = close


func is_valid(state: GameState) -> bool:
	return state.nature.travellers_closed != closed


func apply(state: GameState) -> void:
	state.nature.set_travellers_closed(closed)
