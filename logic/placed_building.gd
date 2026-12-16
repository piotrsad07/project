class_name PlacedBuilding
extends RefCounted
## One building that exists on the map.

var type: BuildingType
## Grid tile of the building's top-left corner.
var grid_position: Vector2i


func _init(building_type: BuildingType, position: Vector2i) -> void:
	type = building_type
	grid_position = position


## Every grid tile this building covers.
func cells() -> Array[Vector2i]:
	return PlacedBuilding.cells_for(type, grid_position)


## Every grid tile a building of this type would cover at this position.
static func cells_for(building_type: BuildingType, position: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dy in building_type.footprint.y:
		for dx in building_type.footprint.x:
			result.append(position + Vector2i(dx, dy))
	return result
