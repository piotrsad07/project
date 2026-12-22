class_name ClearingMarks
extends RefCounted
## The tiles the player marked to be cleared (trees and stumps). Only the list: who clears
## them and how is ClearingService. GameState keeps one (GameState.clearing); saves store it.

## Sent when a mark is added or removed.
signal changed

var _cells: Dictionary[Vector2i, bool] = {}


## True if the tile holds something that can be cleared: a tree or a stump.
static func can_mark(map: MapData, cell: Vector2i) -> bool:
	if not map.in_bounds(cell.x, cell.y):
		return false
	var tile := map.get_tile(cell.x, cell.y)
	return tile == MapData.Tile.TREE or tile == MapData.Tile.STUMP


func has(cell: Vector2i) -> bool:
	return _cells.has(cell)


func cells() -> Array[Vector2i]:
	return _cells.keys()


func size() -> int:
	return _cells.size()


func add(new_cells: Array[Vector2i]) -> void:
	for cell in new_cells:
		_cells[cell] = true
	changed.emit()


func remove(old_cells: Array[Vector2i]) -> void:
	for cell in old_cells:
		_cells.erase(cell)
	changed.emit()
