class_name RegionPaths
extends RefCounted
## The paths from your village to the neighbours: one route each, drawn on the world map and
## laid as dirt tracks on the land you own, so the two match. No nodes.

const TRACK: RoadDef = preload("res://data/roads/track.tres")
const STEPS := 24
## How far the path swings to each side, in tiles.
const SWING := 6.0
## Ground a track clears to grass.
const CLEARED: Array[MapData.Tile] = [MapData.Tile.TREE, MapData.Tile.STONE, MapData.Tile.BERRY_BUSH,
		MapData.Tile.BERRY_BUSH_EMPTY, MapData.Tile.STUMP, MapData.Tile.SAPLING, MapData.Tile.CLAY,
		MapData.Tile.SAND, MapData.Tile.MOUNTAIN]


## The route to this village in world tiles, from the middle of the start cell.
static func points(place: RegionPlace, cell_size: Vector2) -> PackedVector2Array:
	var home := cell_size / 2.0
	var end := Vector2(place.cell) * cell_size + Vector2(place.spot)
	var side := (end - home).orthogonal().normalized()
	var result := PackedVector2Array()
	for i in STEPS + 1:
		var t := i / float(STEPS)
		result.append(home.lerp(end, t) + side * sin(t * TAU * 1.5 + place.id) * SWING * sin(t * PI))
	return result


## Lays every route's tiles that fall inside `area`. A river on the way gets a crossing.
static func lay(state: GameState, area: Rect2i) -> void:
	var size := Vector2(state.map_settings.width, state.map_settings.height)
	for place in state.region.places:
		if place.hamlet:
			continue
		for cell in _tiles(points(place, size)):
			if area.has_point(cell) and state.is_on_map(cell):
				_lay_tile(state, cell)


## Every tile along a line, each one sharing a side with the next.
static func _tiles(line: PackedVector2Array) -> Array[Vector2i]:
	var result: Array[Vector2i] = [Vector2i(line[0].floor())]
	for i in range(1, line.size()):
		var target := Vector2i(line[i].floor())
		while result[-1] != target:
			var gap := target - result[-1]
			var step := Vector2i(signi(gap.x), 0) if absi(gap.x) >= absi(gap.y) else Vector2i(0, signi(gap.y))
			result.append(result[-1] + step)
	return result


static func _lay_tile(state: GameState, cell: Vector2i) -> void:
	# No detour: the path just stops short of the sacred grove's quiet ring.
	var alone: Array[Vector2i] = [cell]
	if state.grove.has(cell) or state.grove.would_disturb(alone) or state.road_at(cell) != null:
		return
	var tile := state.map.get_tile(cell.x, cell.y)
	if tile == MapData.Tile.WATER:
		state.set_tile(cell, MapData.Tile.FORD)
		return
	if CLEARED.has(tile):
		state.set_tile(cell, MapData.Tile.GRASS)
	if state.is_tile_buildable(cell):
		state.add_road(TRACK, cell)
