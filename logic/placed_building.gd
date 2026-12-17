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


## The tile just outside the door, where workers go to use this building. It turns with
## the building's rotation.
func entrance_cell() -> Vector2i:
	return grid_position + Footprint.rotate_offset(type.entrance_offset, type.footprint, rotation_degrees)


## Which way the door faces on the map, pointing from the building out to the entrance tile.
func door_direction() -> Vector2i:
	return Footprint.rotate_direction(type.door_direction(), rotation_degrees)
