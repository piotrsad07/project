class_name RoadOffer
extends RefCounted
## Finds the shortest road from a building's door to the roads already laid.

const STEPS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]


## The tiles to lay (door first) so the door joins a road. Empty if the door has a road or
## can't take one, or if no road is within `max_tiles` new tiles. The offered road goes round
## farm fields and the sacred grove's quiet ring.
static func path(state: GameState, road: RoadDef, door: Vector2i, max_tiles: int) -> Array[Vector2i]:
	if road == null or max_tiles < 1 or not _is_open(state, road, door):
		return []
	var came_from: Dictionary[Vector2i, Vector2i] = {door: door}
	var frontier: Array[Vector2i] = [door]
	for length in range(1, max_tiles + 1):
		var next: Array[Vector2i] = []
		for cell in frontier:
			if _touches_road(state, cell):
				return _walk_back(came_from, cell)
			if length < max_tiles:
				_spread(state, road, cell, came_from, next)
		frontier = next
	return []


static func _touches_road(state: GameState, cell: Vector2i) -> bool:
	for step in STEPS:
		var road := state.road_at(cell + step)
		if road != null and not road.carries_water:   # a ditch leads nowhere
			return true
	return false


## Adds the free neighbours of `cell` not seen yet to `next`.
static func _spread(state: GameState, road: RoadDef, cell: Vector2i,
		came_from: Dictionary[Vector2i, Vector2i], next: Array[Vector2i]) -> void:
	for step in STEPS:
		var neighbour := cell + step
		if not came_from.has(neighbour) and _is_open(state, road, neighbour):
			came_from[neighbour] = cell
			next.append(neighbour)


static func _is_open(state: GameState, road: RoadDef, cell: Vector2i) -> bool:
	var tiles: Array[Vector2i] = [cell]
	return state.can_place_road(cell, road) and state.fields.owner_of(cell) == null \
			and not state.grove.would_disturb(tiles)


static func _walk_back(came_from: Dictionary[Vector2i, Vector2i], end: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = [end]
	while came_from[result[-1]] != result[-1]:
		result.append(came_from[result[-1]])
	result.reverse()
	return result
