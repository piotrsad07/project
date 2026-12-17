class_name AddResourcesCommand
extends Command
## "Put these resources into the player's warehouses." Used by the B debug key for now.
## Valid if something fits; whatever doesn't fit is not added (`stored` says what was).

var amounts: Dictionary[ResourceDef, int]
## What was really added, filled in by apply().
var stored: Dictionary[ResourceDef, int] = {}


func _init(resource_amounts: Dictionary[ResourceDef, int]) -> void:
	amounts = resource_amounts


func is_valid(state: GameState) -> bool:
	for resource in amounts:
		if amounts[resource] < 0:
			return false
	return not state.stockpile.room_for(amounts).is_empty()


func apply(state: GameState) -> void:
	var leftover := state.stockpile.add(amounts)
	for resource in amounts:
		var added: int = amounts[resource] - leftover.get(resource, 0)
		if added > 0:
			stored[resource] = added
