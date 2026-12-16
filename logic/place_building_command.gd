class_name PlaceBuildingCommand
extends Command
## "Put a building of this type, turned this way, with its corner on this tile."

var building_type: BuildingType
var grid_position: Vector2i
## Clockwise rotation in degrees: 0, 90, 180 or 270.
var rotation_degrees: int


func _init(type: BuildingType, position: Vector2i, rotation: int = 0) -> void:
	building_type = type
	grid_position = position
	rotation_degrees = rotation


func is_valid(state: GameState) -> bool:
	return state.can_place(building_type, grid_position, rotation_degrees)


func apply(state: GameState) -> void:
	state.add_building(building_type, grid_position, rotation_degrees)
