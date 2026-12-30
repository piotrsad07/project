class_name PlantingSpots
extends RefCounted
## Where foresters may plant saplings, which spot is nearest to walk to, and who has claimed
## which spot, so two foresters never plant on the same tile. A spot is open grass or a bare
## stump that is not on or next to a door, not on a worn path, and whose sapling (later a solid
## tree) would not cut a way between the tiles around it. Saplings and claimed spots count as
## trees already for that check, because they turn solid later (several saplings that each
## looked harmless could otherwise grow into a wall together).

## The 8 tiles around a tile, in order round the ring (each one touches the next one).
const RING: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]

var _state: GameState
var _service: PathfindingService
## Spots a forester is walking to or planting, and who that is.
var _reserved: Dictionary[Vector2i, Worker] = {}


func _init(game_state: GameState, pathfinding: PathfindingService) -> void:
	_state = game_state
	_service = pathfinding


## True if a sapling may be planted here now (see the class description). A caller asking about
## many tiles passes `entrances` and `stood_on` (see entrance_tiles and unit_tiles), so the
## buildings and workers are gone through once and not for every tile.
func is_plantable(cell: Vector2i, entrances: Dictionary = {}, stood_on: Dictionary = {}) -> bool:
	if entrances.is_empty():
		entrances = entrance_tiles()
	if not can_still_plant(cell, entrances):
		return false
	if entrances.has(cell) or _is_next_to_entrance(cell, entrances):
		return false
	if not is_equal_approx(_service.wear_speed(cell), 1.0):
		return false   # a worn path: people walk here
	var taken := stood_on.has(cell) if not stood_on.is_empty() else _has_unit_on(cell)
	if taken or _reserved.has(cell):
		return false
	return not cuts_route(cell)


## True if the tile is still open grass or a bare stump (no building, log pile or road).
## Checked again when planting ends; a worker standing there is fine then.
func can_still_plant(cell: Vector2i, entrances: Dictionary = {}) -> bool:
	if not _state.is_on_map(cell):
		return false
	if _state.building_at(cell) != null or _state.road_at(cell) != null or _state.clearing.has(cell) \
			or (entrances.has(cell) if not entrances.is_empty() else _state.is_entrance_tile(cell)):
		return false
	var tile := _state.map.get_tile(cell.x, cell.y)
	return tile == MapData.Tile.GRASS or tile == MapData.Tile.STUMP


## True if a solid tree on `cell` would split the walkable tiles beside it: two of its four
## side tiles that can walk to each other through `cell` today could then only meet the long
## way round. Steps around the ring of 8 never go through `cell`, so only neighbouring ring
## tiles connect (a diagonal step past `cell` would cut its corner, which isn't allowed).
func cuts_route(cell: Vector2i) -> bool:
	var groups := 0
	var group_has_side := false
	var start := _ring_start(cell)
	if start < 0:
		return false   # the whole ring is walkable (or none of it is)
	for i in RING.size():
		var index := (start + i) % RING.size()
		if _stays_walkable(cell + RING[index]):
			group_has_side = group_has_side or _is_side(index)
			continue
		if group_has_side:
			groups += 1
		group_has_side = false
	if group_has_side:
		groups += 1
	return groups > 1


## Free planting spots inside a building's work radius.
func spots_in_range(building: PlacedBuilding) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var entrances := entrance_tiles()
	var stood_on := unit_tiles()
	for cell in building.work_area_cells():
		if is_plantable(cell, entrances, stood_on):
			result.append(cell)
	return result


## The spot in the building's work radius that is cheapest to walk next to from `from`, as
## {"cell": spot, "path": tiles to a tile beside it}. Stumps come first: grass is only used if
## no stump can be reached. Empty if there is no spot.
func find_nearest(building: PlacedBuilding, from: Vector2i) -> Dictionary:
	var stumps: Array[Vector2i] = []
	var grass: Array[Vector2i] = []
	for cell in spots_in_range(building):
		if _state.map.get_tile(cell.x, cell.y) == MapData.Tile.STUMP:
			stumps.append(cell)
		else:
			grass.append(cell)
	var best := _cheapest(stumps, from)
	return best if not best.is_empty() else _cheapest(grass, from)


## True if a forester has claimed this spot.
func is_reserved(cell: Vector2i) -> bool:
	return _reserved.has(cell)


## Who has claimed this spot (null if nobody).
func reserved_by(cell: Vector2i) -> Worker:
	return _reserved.get(cell)


## Claims a spot for a worker. False if someone else has it or it can't be planted.
func reserve(cell: Vector2i, worker: Worker) -> bool:
	if _reserved.has(cell):
		return _reserved[cell] == worker
	if not is_plantable(cell):
		return false
	_reserved[cell] = worker
	return true


## Gives up the claim on a spot.
func release(cell: Vector2i) -> void:
	_reserved.erase(cell)


## Drops claims whose forester is no longer going to that spot or planting it (it was
## unassigned, its building was demolished, or it gave up).
func release_stale() -> void:
	for cell: Vector2i in _reserved.keys():
		var worker: Worker = _reserved[cell]
		var task := worker.task as PlantTreeTask
		if worker.workplace == null or task == null or task.spot != cell:
			_reserved.erase(cell)


## Plants: the claim ends and the tile becomes the tree's sapling.
func plant(cell: Vector2i, tree: TreeDef) -> void:
	release(cell)
	_state.set_tile(cell, tree.sapling_tile)


## Of these spots, the one cheapest to walk next to (same search as TreeService.find_nearest:
## nearest first, stopping once even a straight walk would cost more than the best route).
func _cheapest(candidates: Array[Vector2i], from: Vector2i) -> Dictionary:
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a - from).length_squared() < Vector2(b - from).length_squared())
	var best := {}
	var best_cost := INF
	for cell in candidates:
		var lower_bound := maxf(Vector2(cell - from).length() - 1.0, 0.0) * _service.min_weight()
		if lower_bound > best_cost:
			break
		var path := _service.find_path_next_to(from, cell)
		if path.is_empty():
			continue
		var cost := _service.path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = {"cell": cell, "path": path}
	return best


## Every building's entrance tile, as a set.
func entrance_tiles() -> Dictionary:
	var result := {}
	for building in _state.buildings:
		result[building.entrance_cell()] = true
	return result


## Every tile a worker stands on, as a set (empty when nobody can tell).
func unit_tiles() -> Dictionary:
	var result := {}
	if _state.unit_tiles.is_valid():
		for cell: Vector2i in _state.unit_tiles.call():
			result[cell] = true
	return result


## True if one of the 8 tiles around `cell` is a building's entrance (a sapling there could
## later block the way to the door).
func _is_next_to_entrance(cell: Vector2i, entrances: Dictionary) -> bool:
	for offset in RING:
		if entrances.has(cell + offset):
			return true
	return false


## True if some worker stands on this tile.
func _has_unit_on(cell: Vector2i) -> bool:
	return _state.unit_tile_check.is_valid() and _state.unit_tile_check.call(cell)


## The ring index of a solid tile, so a walk round the ring starts at the edge of a group;
## -1 if no ring tile is solid.
func _ring_start(cell: Vector2i) -> int:
	for index in RING.size():
		if not _stays_walkable(cell + RING[index]):
			return index
	return -1


## True if the tile is walkable now and will stay so: a sapling, or a spot a forester has
## claimed, will become a solid tree.
func _stays_walkable(cell: Vector2i) -> bool:
	if not _service.is_walkable(cell) or _reserved.has(cell):
		return false
	return _state.map.get_tile(cell.x, cell.y) != MapData.Tile.SAPLING


## True for the ring positions straight beside the tile (not the corners).
static func _is_side(index: int) -> bool:
	return index % 2 == 0
