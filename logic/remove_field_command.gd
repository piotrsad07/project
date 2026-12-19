class_name RemoveFieldCommand
extends Command
## "Take the fields of this farm in this rectangle away." Valid if the farm owns at least one
## field tile in the rectangle. Those tiles turn back into grass.

var building: PlacedBuilding
var rect: Rect2i
## The tiles that were removed (filled by apply, for the UI).
var removed: Array[Vector2i] = []


func _init(farm: PlacedBuilding, area: Rect2i) -> void:
	building = farm
	rect = area


func is_valid(state: GameState) -> bool:
	if building == null or not state.buildings.has(building):
		return false
	return not _owned_cells(state).is_empty()


func apply(state: GameState) -> void:
	removed = _owned_cells(state)
	state.fields.remove_cells(removed)


func _owned_cells(state: GameState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in state.fields.cells_of(building):
		if rect.has_point(cell):
			result.append(cell)
	return result
