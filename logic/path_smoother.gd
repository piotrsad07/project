class_name PathSmoother
extends RefCounted
## Removes unneeded waypoints from a tile path.
## A waypoint goes when a straight line between its neighbours is clear:
## every tile the line crosses is walkable, and the line doesn't squeeze past
## the corner of a solid tile. A shortcut is only taken if it doesn't cost more
## than the route it replaces, so units still follow roads instead of cutting
## across grass. Rules only: no nodes, no drawing.

## Costs closer than this count as equal (floating point noise).
const COST_TOLERANCE := 0.0001
## Two line crossings closer than this count as one (a line through a tile corner).
const CORNER_TOLERANCE := 0.000001


## The path with the unneeded waypoints removed. The first and last tile stay.
static func smooth(path: Array[Vector2i], service: PathfindingService) -> Array[Vector2i]:
	if path.size() <= 2:
		return path.duplicate()
	# The cost of each step of the route, worked out once (-1.0 if blocked).
	var steps := PackedFloat64Array()
	for i in range(1, path.size()):
		steps.append(line_cost(path[i - 1], path[i], service))
	var result: Array[Vector2i] = [path[0]]
	var anchor := 0
	while anchor < path.size() - 1:
		var next := _farthest_shortcut(path, steps, anchor, service)
		result.append(path[next])
		anchor = next
	return result


## Cost of walking straight from one tile centre to another: each tile's cost
## times the length of line inside it. Returns -1.0 if the line is blocked.
static func line_cost(from: Vector2i, to: Vector2i, service: PathfindingService) -> float:
	var total := 0.0
	for crossing in _crossings(Vector2(from) + Vector2(0.5, 0.5), Vector2(to) + Vector2(0.5, 0.5), service):
		var cell: Vector2i = crossing[0]
		if not service.is_walkable(cell):
			return -1.0
		total += service.get_cost(cell) * (crossing[1] as float)
	return total


## Cost of a route made of straight lines between the given tiles (-1.0 if any is blocked).
static func route_cost(points: Array[Vector2i], service: PathfindingService) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		var cost := line_cost(points[i - 1], points[i], service)
		if cost < 0.0:
			return -1.0
		total += cost
	return total


## Index of the furthest waypoint that can be reached from `anchor` in one
## clear, no-dearer line. Always at least the next waypoint.
static func _farthest_shortcut(path: Array[Vector2i], steps: PackedFloat64Array, anchor: int,
		service: PathfindingService) -> int:
	for candidate in range(path.size() - 1, anchor + 1, -1):
		var straight := line_cost(path[anchor], path[candidate], service)
		if straight < 0.0:
			continue
		var original := _sum_of(steps, anchor, candidate)
		if straight <= original + COST_TOLERANCE:
			return candidate
	return anchor + 1


## The same sum route_cost makes for the steps from waypoint `from` to waypoint `to`.
static func _sum_of(steps: PackedFloat64Array, from: int, to: int) -> float:
	var total := 0.0
	for i in range(from, to):
		if steps[i] < 0.0:
			return -1.0
		total += steps[i]
	return total


## True if a straight line between two points is clear: every tile it passes through is
## walkable, and a line through a tile corner also needs both tiles beside that corner.
## Points are in tile units (tile (3, 5) covers x 3 to 4 and y 5 to 6), so they can be
## anywhere, not just tile centres. This is the same check the smoothing uses.
static func is_line_clear(from_point: Vector2, to_point: Vector2, service: PathfindingService) -> bool:
	for crossing in _crossings(from_point, to_point, service):
		if not service.is_walkable(crossing[0] as Vector2i):
			return false
	return true


## Every tile a line passes through, as [tile, length of line inside it]. A line through
## a tile corner also lists the two tiles beside that corner, with length 0, so solid
## tiles there block it. The list ends early at the first blocked tile: the line is no use then.
static func _crossings(from_point: Vector2, to_point: Vector2, service: PathfindingService) -> Array:
	var result: Array = []
	var delta := to_point - from_point
	var total := delta.length()
	var cell := Vector2i(floori(from_point.x), floori(from_point.y))
	var end_cell := Vector2i(floori(to_point.x), floori(to_point.y))
	if cell == end_cell:
		result.append([cell, total])
		return result
	var step := Vector2i(int(signf(delta.x)), int(signf(delta.y)))
	# How far along the line (0 to 1) one whole tile is crossed in x, and in y.
	var delta_x := 1.0 / absf(delta.x) if delta.x != 0.0 else INF
	var delta_y := 1.0 / absf(delta.y) if delta.y != 0.0 else INF
	# How far along the line the first tile edge is, in x and in y.
	var next_x := INF
	if delta.x > 0.0:
		next_x = (cell.x + 1.0 - from_point.x) * delta_x
	elif delta.x < 0.0:
		next_x = (from_point.x - cell.x) * delta_x
	var next_y := INF
	if delta.y > 0.0:
		next_y = (cell.y + 1.0 - from_point.y) * delta_y
	elif delta.y < 0.0:
		next_y = (from_point.y - cell.y) * delta_y
	var entered := 0.0
	var guard := absi(end_cell.x - cell.x) + absi(end_cell.y - cell.y) + 2
	while cell != end_cell and guard > 0:
		guard -= 1
		if not service.is_walkable(cell):
			result.append([cell, 0.0])
			return result
		var edge := minf(next_x, next_y)
		result.append([cell, (edge - entered) * total])
		entered = edge
		if absf(next_x - next_y) <= CORNER_TOLERANCE:
			result.append([cell + Vector2i(step.x, 0), 0.0])
			result.append([cell + Vector2i(0, step.y), 0.0])
			cell += step
			next_x += delta_x
			next_y += delta_y
		elif next_x < next_y:
			cell.x += step.x
			next_x += delta_x
		else:
			cell.y += step.y
			next_y += delta_y
	result.append([cell, (1.0 - entered) * total])
	return result
