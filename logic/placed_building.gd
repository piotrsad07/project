class_name PlacedBuilding
extends RefCounted
## One building that exists on the map.

## Sent when `status` changes (the building's label listens to this).
signal status_changed
## Sent when a log pile's owner lets go of it (the resource bar counts it from then on).
signal owner_changed

var type: BuildingDef
## Grid tile of the building's top-left corner (after rotating).
var grid_position: Vector2i
## Clockwise rotation in degrees: 0, 90, 180 or 270.
var rotation_degrees: int
## What this building holds. Its capacity comes from the building's `storage` data.
var storage: BuildingStorage
## Not null while the building is still a construction site (see ConstructionSite). Then
## `storage` is the site's materials store; the real storage comes when it is finished.
var construction: ConstructionSite = null
## A log pile's woodcutter: only it takes from the pile while it is set. Haulers, construction
## sites and the resource total ignore the pile until the owner lets go (see release_owner).
var owner_worker: Worker = null
## What is wrong right now, e.g. "No trees" ("" = nothing). Set by the rules, shown by the view.
var status: String = ""


func _init(building_type: BuildingDef, position_on_grid: Vector2i, rotation: int = 0) -> void:
	type = building_type
	grid_position = position_on_grid
	rotation_degrees = rotation
	storage = BuildingStorage.new(building_type.storage)


## True while this is an unfinished construction site.
func is_under_construction() -> bool:
	return construction != null


## True for a finished warehouse (a site never counts as a warehouse).
func is_warehouse() -> bool:
	return type.is_warehouse and construction == null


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


## Short text about what is wrong, shown above the building (e.g. "No trees"); "" when all is well.
func set_status(text: String) -> void:
	if text == status:
		return
	status = text
	status_changed.emit()


## Hands a log pile over to everyone: haulers may now take from it (its woodcutter left).
func release_owner() -> void:
	if owner_worker == null:
		return
	owner_worker = null
	owner_changed.emit()


## True for a pile that only its woodcutter may take from (see `owner_worker`).
func is_owned_pile() -> bool:
	return type.is_pile and owner_worker != null
