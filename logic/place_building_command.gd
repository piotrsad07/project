class_name PlaceBuildingCommand
extends Command
## "Put a building of this type, turned this way, with its corner on this tile."
## Only valid if the spot is free and the player has enough resources to ever finish it.
## Applying it creates a construction site: nothing is paid at once, but the materials are
## reserved (they no longer count as spendable) until workers carry them to the site.

var building_type: BuildingDef
var grid_position: Vector2i
## Clockwise rotation in degrees: 0, 90, 180 or 270.
var rotation_degrees: int
## The construction site this command created, filled in by apply().
var site: PlacedBuilding = null


func _init(type: BuildingDef, position_on_grid: Vector2i, rotation: int = 0) -> void:
	building_type = type
	grid_position = position_on_grid
	rotation_degrees = rotation


func is_valid(state: GameState) -> bool:
	return state.can_place(building_type, grid_position, rotation_degrees) \
		and state.can_afford(building_type)


func apply(state: GameState) -> void:
	site = state.add_construction_site(building_type, grid_position, rotation_degrees)
