class_name PlaceFieldCommand
extends Command
## "Make this rectangle fields of this farm." Valid if the building is a finished farm on the map,
## the rectangle is not empty and fully within its field distance, at least one tile can become a
## field, and the farm would not own more than `max_field_tiles`. Unsuitable tiles are skipped.

var building: PlacedBuilding
var rect: Rect2i
## The tiles that were made fields (filled by apply, for the UI).
var added: Array[Vector2i] = []


func _init(farm: PlacedBuilding, area: Rect2i) -> void:
	building = farm
	rect = area


func is_valid(state: GameState) -> bool:
	if building == null or not state.buildings.has(building):
		return false
	if building.is_under_construction() or building.type.max_field_distance <= 0:
		return false
	if not state.fields.is_rect_in_reach(building, rect):
		return false
	var cells := state.fields.cells_to_add(building, rect)
	if cells.is_empty():
		return false
	return state.fields.cells_of(building).size() + cells.size() <= building.type.max_field_tiles


func apply(state: GameState) -> void:
	added = state.fields.cells_to_add(building, rect)
	state.fields.add_cells(building, added)
	state.history.record_fields(building, added)
