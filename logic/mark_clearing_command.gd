class_name MarkClearingCommand
extends Command
## "Clear the trees and stumps in this rectangle." Marks them; if every one of them is marked
## already, it takes the marks off instead. Invalid if the rectangle holds no tree or stump.
## Trees of a sacred grove are only marked by a rectangle that holds nothing else, so a big
## drag can't fell them by accident.

## Tiles: `position` is the top-left tile, `size` the number of tiles across and down.
var rect: Rect2i
## Filled by apply(): how many tiles changed, and whether they were unmarked.
var count: int = 0
var unmarked: bool = false
## Grove trees this drag left alone, and grove trees it marked for felling.
var grove_skipped: int = 0
var grove_marked: int = 0


func _init(area: Rect2i) -> void:
	rect = area


func is_valid(state: GameState) -> bool:
	return not _targets(state).is_empty()


func apply(state: GameState) -> void:
	var targets := _targets(state)
	var ordinary := targets.filter(func(cell: Vector2i) -> bool: return not _is_sacred(state, cell))
	var fresh: Array[Vector2i] = []
	for cell in (targets if ordinary.is_empty() else ordinary):
		if not state.clearing.has(cell):
			fresh.append(cell)
	grove_skipped = 0
	grove_marked = 0
	if not fresh.is_empty():
		grove_marked = fresh.filter(func(cell: Vector2i) -> bool: return _is_sacred(state, cell)).size()
		if not ordinary.is_empty():
			grove_skipped = targets.filter(func(cell: Vector2i) -> bool:
				return _is_sacred(state, cell) and not state.clearing.has(cell)).size()
	unmarked = fresh.is_empty()
	if unmarked:
		count = targets.size()
		state.clearing.remove(targets)
	else:
		count = fresh.size()
		state.clearing.add(fresh)


## A grove tree that still counts: felling it would lose the reward.
func _is_sacred(state: GameState, cell: Vector2i) -> bool:
	return state.grove.is_sacred() and state.grove.has(cell)


func _targets(state: GameState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var area := rect.intersection(state.map.rect())
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if ClearingMarks.can_mark(state.map, Vector2i(x, y)):
				result.append(Vector2i(x, y))
	return result
