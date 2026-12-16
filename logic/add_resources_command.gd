class_name AddResourcesCommand
extends Command
## "Give the player these resources." Used by the B debug key for now.

var amounts: Dictionary[ResourceDef, int]


func _init(resource_amounts: Dictionary[ResourceDef, int]) -> void:
	amounts = resource_amounts


func is_valid(_state: GameState) -> bool:
	for resource in amounts:
		if amounts[resource] < 0:
			return false
	return true


func apply(state: GameState) -> void:
	state.stock.add(amounts)
