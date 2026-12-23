class_name MoveBuildingCommand
extends Command
## "Move the finished building on this tile so its corner is on that tile, turned this way."
## Only valid if the building can be moved (see GameState.move_problem), the new spot is free
## while the old building still stands, and the player has the move materials (a share of the
## cost, GameRulesDef.move_cost_ratio). Applying it creates a move site at the new spot; the
## building keeps working where it is until builders finish the site, then jumps there.
## Demolishing the move site cancels the move and returns what was delivered.

var cell: Vector2i
var grid_position: Vector2i
## Clockwise rotation in degrees: 0, 90, 180 or 270.
var rotation_degrees: int
## The move site this command created, filled in by apply().
var site: PlacedBuilding = null


func _init(building_cell: Vector2i, target_position: Vector2i, rotation: int = 0) -> void:
	cell = building_cell
	grid_position = target_position
	rotation_degrees = rotation


func is_valid(state: GameState) -> bool:
	var building := state.building_at(cell)
	if state.move_problem(building) != "":
		return false
	return state.can_place(building.type, grid_position, rotation_degrees) \
		and state.stockpile.can_afford(state.move_cost(building))


func apply(state: GameState) -> void:
	site = state.add_move_site(state.building_at(cell), grid_position, rotation_degrees)
	state.history.record_site(site)
