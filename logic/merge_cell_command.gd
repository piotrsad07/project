class_name MergeCellCommand
extends Command
## "Add this neighbouring world cell to the settlement."
## Valid when the cell touches an owned cell and was scouted, the settlement has enough settlers for the next
## merge milestone and the player can pay the food. Applying it pays and grows the world.

var cell: Vector2i
## How many settlers the settlement has (the caller knows; the game state doesn't count them).
var population: int


func _init(target: Vector2i, settlers: int) -> void:
	cell = target
	population = settlers


func is_valid(state: GameState) -> bool:
	return state.world.can_merge(cell) and state.world.is_scouted(cell) \
		and state.region.place_in_cell(cell) == null \
		and population >= state.rules.merge_population_needed(state.world.merges_done()) \
		and state.stockpile.can_afford(state.rules.merge_cost())


func apply(state: GameState) -> void:
	state.stockpile.spend(state.rules.merge_cost())
	state.merge_cell(cell)
