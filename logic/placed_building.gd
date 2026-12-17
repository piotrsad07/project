class_name PlacedBuilding
extends RefCounted
## One building that exists on the map.

var type: BuildingDef
## Grid tile of the building's top-left corner (after rotating).
var grid_position: Vector2i
## Clockwise rotation in degrees: 0, 90, 180 or 270.
var rotation_degrees: int
## What this building holds. Its capacity comes from the building's `storage` data.
var storage: BuildingStorage


func _init(building_type: BuildingDef, position_on_grid: Vector2i, rotation: int = 0) -> void:
	type = building_type
	grid_position = position_on_grid
	rotation_degrees = rotation
	storage = BuildingStorage.new(building_type.storage)


## Every grid tile this building covers.
func cells() -> Array[Vector2i]:
	return Footprint.cells(type.footprint, grid_position, rotation_degrees)


## Width and depth in tiles after rotating.
func size() -> Vector2i:
	return Footprint.rotated_size(type.footprint, rotation_degrees)
