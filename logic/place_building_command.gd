class_name PlaceBuildingCommand
extends Command
## "Put a building of this type with its corner on this tile."

var building_type: BuildingType
var grid_position: Vector2i


func _init(type: BuildingType, position: Vector2i) -> void:
	building_type = type
	grid_position = position


func is_valid(state: GameState) -> bool:
	return state.can_place(building_type, grid_position)


func apply(state: GameState) -> void:
	state.add_building(building_type, grid_position)
