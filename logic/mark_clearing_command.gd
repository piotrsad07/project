class_name MarkClearingCommand
extends Command
## "Clear the trees and stumps in this rectangle." Marks them; if every one of them is marked
## already, it takes the marks off instead. Invalid if the rectangle holds no tree or stump.

## Tiles: `position` is the top-left tile, `size` the number of tiles across and down.
var rect: Rect2i
## Filled by apply(): how many tiles changed, and whether they were unmarked.
var count: int = 0
var unmarked: bool = false


func _init(area: Rect2i) -> void:
	rect = area


func is_valid(state: GameState) -> bool:
	return not _targets(state).is_empty()


func apply(state: GameState) -> void:
	var targets := _targets(state)
	var fresh: Array[Vector2i] = []
	for cell in targets:
		if not state.clearing.has(cell):
			fresh.append(cell)
	unmarked = fresh.is_empty()
	if unmarked:
		count = targets.size()
		state.clearing.remove(targets)
	else:
		count = fresh.size()
		state.clearing.add(fresh)


func _targets(state: GameState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var area := rect.intersection(state.map.rect())
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if ClearingMarks.can_mark(state.map, Vector2i(x, y)):
				result.append(Vector2i(x, y))
	return result
