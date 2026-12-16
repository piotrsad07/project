class_name PlaceBuildingCommand
extends Command
## "Put a building of this type, turned this way, with its corner on this tile."
## Only valid if the spot is free and the player can pay; applying it pays the cost.

var building_type: BuildingType
var grid_position: Vector2i
## Clockwise rotation in degrees: 0, 90, 180 or 270.
var rotation_degrees: int


func _init(type: BuildingType, position_on_grid: Vector2i, rotation: int = 0) -> void:
	building_type = type
	grid_position = position_on_grid
	rotation_degrees = rotation


func is_valid(state: GameState) -> bool:
	return state.can_place(building_type, grid_position, rotation_degrees) \
		and state.can_afford(building_type)


func apply(state: GameState) -> void:
	state.stock.spend(ResourceStock.cost_of(building_type))
	state.add_building(building_type, grid_position, rotation_degrees)
