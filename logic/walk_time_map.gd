class_name WalkTimeMap
extends RefCounted
## How far every walkable tile is from the nearest storehouse, counted as walking cost.
## A cost of 1.0 is one straight step on grass; roads cost less, hills and trees more.
## One search spreads out from all storehouse doors at once (Dijkstra's method), so it
## stays quick however many storehouses there are.

var _area: Rect2i
## One entry per tile, row by row: the cost of stepping onto it (0 = can't walk there).
var _weights: PackedFloat64Array = PackedFloat64Array()
## One entry per tile: the cheapest cost found so far (INF = not reached).
var _costs: PackedFloat64Array = PackedFloat64Array()
## The waiting list, a binary heap: the cheapest tile is always at position 0.
var _heap_costs: PackedFloat64Array = PackedFloat64Array()
var _heap_cells: PackedInt32Array = PackedInt32Array()


## The walking cost from the nearest of the `starts` tiles to every tile that can be reached.
## Start tiles that can't be walked on are ignored. Unreachable tiles are left out.
static func compute(service: PathfindingService, area: Rect2i, starts: Array[Vector2i]) -> Dictionary[Vector2i, float]:
	var search := WalkTimeMap.new()
	search._read_weights(service, area)
	search._add_starts(starts)
	search._spread()
	return search._result()


func _read_weights(service: PathfindingService, area: Rect2i) -> void:
	_area = area
	var count := area.size.x * area.size.y
	_weights.resize(count)
	_costs.resize(count)
	_costs.fill(INF)
	for i in count:
		_weights[i] = service.get_cost(_cell_of(i))


func _add_starts(starts: Array[Vector2i]) -> void:
	for cell in starts:
		if not _area.has_point(cell):
			continue
		var local := cell - _area.position
		var index := local.y * _area.size.x + local.x
		if _weights[index] > 0.0:
			_costs[index] = 0.0
			_push(0.0, index)


## Takes the cheapest waiting tile again and again, and offers its eight neighbours a way through it.
func _spread() -> void:
	var width := _area.size.x
	var height := _area.size.y
	var diagonal := sqrt(2.0)
	while not _heap_cells.is_empty():
		var cost := _heap_costs[0]
		var index := _heap_cells[0]
		_pop()
		if cost > _costs[index]:
			continue   # an old entry: a cheaper way was found since
		var x := index % width
		var y := int(index / float(width))
		var west := x > 0 and _weights[index - 1] > 0.0
		var east := x < width - 1 and _weights[index + 1] > 0.0
		var north := y > 0 and _weights[index - width] > 0.0
		var south := y < height - 1 and _weights[index + width] > 0.0
		if west:
			_offer(index - 1, cost, 1.0)
		if east:
			_offer(index + 1, cost, 1.0)
		if north:
			_offer(index - width, cost, 1.0)
		if south:
			_offer(index + width, cost, 1.0)
		# A diagonal step needs both tiles beside it to be free.
		if north and west:
			_offer(index - width - 1, cost, diagonal)
		if north and east:
			_offer(index - width + 1, cost, diagonal)
		if south and west:
			_offer(index + width - 1, cost, diagonal)
		if south and east:
			_offer(index + width + 1, cost, diagonal)


## Remembers the way to `index` if it is the cheapest so far. `length` is 1 or the diagonal.
func _offer(index: int, from_cost: float, length: float) -> void:
	var weight := _weights[index]
	if weight <= 0.0:
		return
	var cost := from_cost + weight * length
	if cost < _costs[index]:
		_costs[index] = cost
		_push(cost, index)


func _push(cost: float, index: int) -> void:
	var at := _heap_cells.size()
	_heap_costs.append(cost)
	_heap_cells.append(index)
	while at > 0:
		var parent := (at - 1) >> 1
		if _heap_costs[parent] <= cost:
			break
		_heap_costs[at] = _heap_costs[parent]
		_heap_cells[at] = _heap_cells[parent]
		at = parent
	_heap_costs[at] = cost
	_heap_cells[at] = index


## Removes the cheapest entry: the last one moves to the top and sinks to its place.
func _pop() -> void:
	var size := _heap_cells.size() - 1
	var cost := _heap_costs[size]
	var index := _heap_cells[size]
	_heap_costs.resize(size)
	_heap_cells.resize(size)
	if size == 0:
		return
	var at := 0
	while at * 2 + 1 < size:
		var child := at * 2 + 1
		if child + 1 < size and _heap_costs[child + 1] < _heap_costs[child]:
			child += 1
		if _heap_costs[child] >= cost:
			break
		_heap_costs[at] = _heap_costs[child]
		_heap_cells[at] = _heap_cells[child]
		at = child
	_heap_costs[at] = cost
	_heap_cells[at] = index


func _result() -> Dictionary[Vector2i, float]:
	var result: Dictionary[Vector2i, float] = {}
	for i in _costs.size():
		if _costs[i] < INF:
			result[_cell_of(i)] = _costs[i]
	return result


func _cell_of(index: int) -> Vector2i:
	var width := _area.size.x
	return _area.position + Vector2i(index % width, int(index / float(width)))
