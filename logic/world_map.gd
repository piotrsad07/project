class_name WorldMap
extends RefCounted
## The world as a grid of cells; one cell is one settlement map. This records which cells the
## settlement owns. Any cell that shares an edge with an owned cell can be merged, so the
## settlement may grow into an L shape. Pure data: nothing is drawn here.

## Sent after a cell was added to the settlement.
signal cell_merged(cell: Vector2i)
## Sent when scouts came back from a cell.
signal cell_scouted(cell: Vector2i)

const START_CELL := Vector2i.ZERO
const NEIGHBOUR_OFFSETS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var _owned: Dictionary[Vector2i, bool] = {}
var _scouted: Dictionary[Vector2i, bool] = {}


func _init() -> void:
	_owned[START_CELL] = true


func owns(cell: Vector2i) -> bool:
	return _owned.has(cell)


## True if the resources of the cell are known (owned land always is).
func is_scouted(cell: Vector2i) -> bool:
	return owns(cell) or _scouted.has(cell)


## Cells scouted by a party (owned ones may be among them).
func scouted_cells() -> Array[Vector2i]:
	return _scouted.keys()


func mark_scouted(cell: Vector2i) -> void:
	_scouted[cell] = true
	cell_scouted.emit(cell)


## Cells from your nearest land, diagonals counting as one step (0 = owned).
func distance(cell: Vector2i) -> int:
	var best := -1
	for own in _owned:
		var steps := maxi(absi(cell.x - own.x), absi(cell.y - own.y))
		if best < 0 or steps < best:
			best = steps
	return best


## Every owned cell, in the order they were added (the start cell first).
func owned_cells() -> Array[Vector2i]:
	return _owned.keys()


## How many cells are owned.
func count() -> int:
	return _owned.size()


## How many cells were merged on top of the start cell.
func merges_done() -> int:
	return _owned.size() - 1


## True if the cell is not owned yet and touches an owned cell along an edge.
func can_merge(cell: Vector2i) -> bool:
	if owns(cell):
		return false
	for offset in NEIGHBOUR_OFFSETS:
		if owns(cell + offset):
			return true
	return false


## Every cell that could be merged now (no duplicates).
func mergeable_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in _owned:
		for offset in NEIGHBOUR_OFFSETS:
			var next: Vector2i = cell + offset
			if can_merge(next) and not result.has(next):
				result.append(next)
	return result


## The smallest rectangle of cells (in cell units) that holds every owned cell.
func cell_bounds() -> Rect2i:
	var bounds := Rect2i(START_CELL, Vector2i.ONE)
	for cell in _owned:
		bounds = bounds.expand(cell).expand(cell + Vector2i.ONE)
	return bounds


## Adds a cell without checking. Use execute(MergeCellCommand) instead.
func merge(cell: Vector2i) -> void:
	_owned[cell] = true
	cell_merged.emit(cell)
