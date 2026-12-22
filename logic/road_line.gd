class_name RoadLine
extends RefCounted
## The tiles of an L-shaped road from one tile to another, and what they cost.


## Every tile of the L, from `start` to `end`, each once. `x_first` picks which leg comes first.
static func cells(start: Vector2i, end: Vector2i, x_first: bool) -> Array[Vector2i]:
	var corner := Vector2i(end.x, start.y) if x_first else Vector2i(start.x, end.y)
	var result: Array[Vector2i] = [start]
	_append_leg(result, corner)
	_append_leg(result, end)
	return result


## The tiles of `line` that can take this road. The others are skipped and cost nothing.
static func buildable(state: GameState, road: RoadDef, line: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in line:
		if state.can_place_road(cell, road):
			result.append(cell)
	return result


## The price of `tile_count` tiles of this road.
static func total_cost(road: RoadDef, tile_count: int) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	if tile_count <= 0:
		return result
	for resource in road.cost:
		result[resource] = road.cost[resource] * tile_count
	return result


## Adds the straight run of tiles after the last one, up to and including `target`.
static func _append_leg(line: Array[Vector2i], target: Vector2i) -> void:
	var step := (target - line[-1]).sign()
	while line[-1] != target:
		line.append(line[-1] + step)
