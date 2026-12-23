class_name WalkRegions
extends RefCounted
## Numbers the joined areas of walkable tiles, so PathfindingService can tell at once that there
## is no way between two tiles. A diagonal step needs both tiles beside it free, so areas are
## joined through the four sides only. The numbers are worked out again, when next asked, after
## a tile was blocked or freed.

var _grid: AStarGrid2D
var _labels: PackedInt32Array = PackedInt32Array()
var _area: Rect2i
var _changed := true


func setup(grid: AStarGrid2D) -> void:
	_grid = grid
	mark_changed()


## A tile was blocked or freed.
func mark_changed() -> void:
	_changed = true


## True if a walk between these two walkable tiles is possible.
func connected(from: Vector2i, to: Vector2i) -> bool:
	update()
	return _labels[_index(from)] == _labels[_index(to)]


## Numbers the areas again if something changed.
func update() -> void:
	if not _changed:
		return
	_changed = false
	_area = _grid.region
	var width := _area.size.x
	var size := width * _area.size.y
	_labels.resize(size)
	# -1 = walkable and not numbered yet, 0 = solid.
	for i in size:
		var cell := _area.position + Vector2i(i % width, int(i / float(width)))
		_labels[i] = 0 if _grid.is_point_solid(cell) else -1
	var label := 0
	var open := PackedInt32Array()
	for start in size:
		if _labels[start] != -1:
			continue
		label += 1
		_labels[start] = label
		open.append(start)
		while not open.is_empty():
			var at := open[open.size() - 1]
			open.resize(open.size() - 1)
			var x := at % width
			for next: int in [at - width, at + width, at - 1 if x > 0 else -1, at + 1 if x < width - 1 else -1]:
				if next >= 0 and next < size and _labels[next] == -1:
					_labels[next] = label
					open.append(next)


func _index(cell: Vector2i) -> int:
	return (cell.y - _area.position.y) * _area.size.x + (cell.x - _area.position.x)
