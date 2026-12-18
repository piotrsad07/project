class_name SetWorkAreaCommand
extends Command
## "Work in this rectangle." Valid if the building is finished and has a work radius, and the
## rectangle is not empty and every tile of it is within the building's `max_work_distance`.
## A rectangle that reaches too far is refused (it is not trimmed).
## Woodcutters and foresters then only look for trees and planting spots inside the rectangle.

var building: PlacedBuilding
## Tiles: `position` is the top-left tile, `size` the number of tiles across and down.
var rect: Rect2i


func _init(work_building: PlacedBuilding, area: Rect2i) -> void:
	building = work_building
	rect = area


func is_valid(state: GameState) -> bool:
	if building == null or not state.buildings.has(building):
		return false
	if building.is_under_construction() or building.type.work_radius <= 0:
		return false
	return building.is_area_in_reach(rect)


func apply(state: GameState) -> void:
	state.set_work_area(building, rect)
