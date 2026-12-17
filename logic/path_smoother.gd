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
	var result: Array[Vector2i] = [path[0]]
	var anchor := 0
	while anchor < path.size() - 1:
		var next := _farthest_shortcut(path, anchor, service)
		result.append(path[next])
		anchor = next
	return result


## Cost of walking straight from one tile centre to another: each tile's cost
## times the length of line inside it. Returns -1.0 if the line is blocked.
static func line_cost(from: Vector2i, to: Vector2i, service: PathfindingService) -> float:
	var total := 0.0
	for crossing in _crossings(from, to):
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
static func _farthest_shortcut(path: Array[Vector2i], anchor: int, service: PathfindingService) -> int:
	for candidate in range(path.size() - 1, anchor + 1, -1):
		var straight := line_cost(path[anchor], path[candidate], service)
		if straight < 0.0:
			continue
		var original := route_cost(path.slice(anchor, candidate + 1), service)
		if straight <= original + COST_TOLERANCE:
			return candidate
	return anchor + 1


## Every tile a line from one tile centre to another passes through, as
## [tile, length of line inside it]. A line through a tile corner also lists
## the two tiles beside that corner, with length 0, so solid tiles there block it.
static func _crossings(from: Vector2i, to: Vector2i) -> Array:
	var result: Array = []
	var delta := Vector2(to - from)
	var total := delta.length()
	var cell := from
	if total == 0.0:
		result.append([cell, 0.0])
		return result
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	# How far along the line (0 to 1) one whole tile is crossed in x, and in y.
	var delta_x := 1.0 / absf(delta.x) if delta.x != 0.0 else INF
	var delta_y := 1.0 / absf(delta.y) if delta.y != 0.0 else INF
	# The line starts in the middle of a tile, so the first edge is half a tile away.
	var next_x := delta_x * 0.5
	var next_y := delta_y * 0.5
	var entered := 0.0
	while cell != to:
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
