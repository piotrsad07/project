class_name MarchFormation
extends RefCounted
## Where each marching settler stands: rows of `rank_width` across the way they marched, the
## first row on the clicked tile and the next ones behind it. Tiles that are blocked, cut off
## or already someone's post are skipped.

## How far behind the first row it looks for free tiles.
const MAX_RANKS := 40


## Which of the four straight directions the march goes in.
static func heading(from: Vector2, to: Vector2i) -> Vector2i:
	var way := Worker.tile_centre(to) - from
	if absf(way.x) > absf(way.y):
		return Vector2i(int(signf(way.x)), 0)
	return Vector2i(0, -1 if way.y < 0.0 else 1)


## A tile for every worker that fits (`target` must be walkable). The front-most workers take
## the first row and keep their left-to-right order, so routes don't cross.
static func places(workers: Array[Worker], target: Vector2i, facing: Vector2i, rank_width: int,
		service: PathfindingService, taken: Dictionary[Vector2i, bool],
		spacing: int = 1) -> Dictionary[Worker, Vector2i]:
	var side := Vector2i(-facing.y, facing.x)
	var ahead := Vector2(facing)
	var across := Vector2(side)
	var waiting := workers.duplicate()
	waiting.sort_custom(func(a: Worker, b: Worker) -> bool:
		return ahead.dot(a.walker.position) > ahead.dot(b.walker.position))
	var result: Dictionary[Worker, Vector2i] = {}
	for rank in MAX_RANKS:
		if waiting.is_empty():
			break
		var row: Array[Vector2i] = []
		for i in rank_width:
			# 0, 1, -1, 2, -2 ... so a short row is centred.
			var offset := int((i + 1) / 2.0) * (1 if i % 2 == 1 else -1)
			var cell := target - facing * rank * spacing + side * offset * spacing
			if row.size() < waiting.size() and not taken.has(cell) and service.connected(target, cell):
				row.append(cell)
		row.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return across.dot(a) < across.dot(b))
		var front: Array = waiting.slice(0, row.size())
		waiting = waiting.slice(row.size())
		front.sort_custom(func(a: Worker, b: Worker) -> bool:
			return across.dot(a.walker.position) < across.dot(b.walker.position))
		for i in row.size():
			result[front[i]] = row[i]
	return result
