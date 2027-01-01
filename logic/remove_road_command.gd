class_name RemoveRoadCommand
extends Command
## "Remove the road (or bridge) on this tile."
## Only valid if there is a road there; a bridge can't go while someone stands on it.
## Applying it removes the tile and pays back part of its cost, the same share as demolishing
## a building (`refund_ratio` of the active GameRulesDef, rounded down for each resource).
## What no warehouse has room for falls on the ground as a pile nearby.

var cell: Vector2i
## What apply() gave back.
var refund: Dictionary[ResourceDef, int] = {}


func _init(target_cell: Vector2i) -> void:
	cell = target_cell


func is_valid(state: GameState) -> bool:
	return state.can_remove_road(cell)


func apply(state: GameState) -> void:
	var road := state.road_at(cell)
	state.remove_road(cell)
	refund = DemolishBuildingCommand.refund_for(road.cost, state.rules.refund_ratio)
	state.drop_pile(state.stockpile.add(refund), cell)
