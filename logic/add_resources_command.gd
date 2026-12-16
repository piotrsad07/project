class_name AddResourcesCommand
extends Command
## "Give the player these resources." Used by the B debug key for now.

var amounts: Dictionary[int, int]


func _init(resource_amounts: Dictionary[int, int]) -> void:
	amounts = resource_amounts


func is_valid(_state: GameState) -> bool:
	for kind in amounts:
		if amounts[kind] < 0:
			return false
	return true


func apply(state: GameState) -> void:
	state.stock.add(amounts)
