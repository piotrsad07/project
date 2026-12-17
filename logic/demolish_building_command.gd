class_name DemolishBuildingCommand
extends Command
## "Demolish the building standing on this tile."
## Only valid if a building stands there (roads, trees and empty tiles do nothing).
## Applying it pays back part of the building's cost into the same stock the cost was paid
## from, then removes the building. Goods stored inside are lost. The share paid back is
## `refund_ratio` of the active GameRulesDef, rounded down for each resource.

## Allowance for floating point error, so e.g. 0.29 x 100 (28.999999...) still counts as 29.
const ROUNDING_TOLERANCE := 0.000001

var cell: Vector2i


func _init(target_cell: Vector2i) -> void:
	cell = target_cell


func is_valid(state: GameState) -> bool:
	return state.building_at(cell) != null


func apply(state: GameState) -> void:
	var building := state.building_at(cell)
	state.stock.add(refund_for(building.type.cost, state.rules.refund_ratio))
	state.remove_building(building)


## What a cost gives back at this ratio: floor(amount x ratio) of each resource.
## Resources that would refund 0 are left out.
static func refund_for(cost: Dictionary[ResourceDef, int], ratio: float) -> Dictionary[ResourceDef, int]:
	var refund: Dictionary[ResourceDef, int] = {}
	for resource in cost:
		var amount := floori(cost[resource] * ratio + ROUNDING_TOLERANCE)
		if amount > 0:
			refund[resource] = amount
	return refund
