class_name HarvestNodeService
extends RefCounted
## Base for things on map tiles that workers walk next to and harvest: trees (TreeService)
## and berry bushes (BushService). It knows which tiles inside a building's work area are
## free, which is cheapest to walk to, and who has claimed which tile, so two workers never
## take the same one. A subclass says what counts as a node (`is_node`) and whether a worker
## is still busy with its claim (`is_claim_active`).

var _state: GameState
var _service: PathfindingService
## Tiles a worker is walking to or working on, and who that is.
var _reserved: Dictionary[Vector2i, Worker] = {}


func _init(state: GameState, service: PathfindingService) -> void:
	_state = state
	_service = service


## True if this tile holds a node (a tree, a full bush). Subclasses override this.
func is_node(_cell: Vector2i) -> bool:
	return false


## True if the worker is still going to or working on this tile. Subclasses override this.
func is_claim_active(_worker: Worker, _cell: Vector2i) -> bool:
	return false


## True if a worker has claimed this tile.
func is_reserved(cell: Vector2i) -> bool:
	return _reserved.has(cell)


## Who has claimed this tile (null if nobody).
func reserved_by(cell: Vector2i) -> Worker:
	return _reserved.get(cell)


## Claims a tile for a worker. False if it is not a node or someone else has it.
func reserve(cell: Vector2i, worker: Worker) -> bool:
	if not is_node(cell) or (_reserved.has(cell) and _reserved[cell] != worker):
		return false
	_reserved[cell] = worker
	return true


## Gives up the claim on a tile.
func release(cell: Vector2i) -> void:
	_reserved.erase(cell)


## Drops claims whose worker is no longer busy with that tile (it was unassigned, its
## building was demolished, or there was no way to the tile any more).
func release_stale() -> void:
	for cell: Vector2i in _reserved.keys():
		var worker: Worker = _reserved[cell]
		if worker.workplace == null or not is_claim_active(worker, cell):
			_reserved.erase(cell)


## Gives up every claim of this building's workers on a tile outside its work area.
func release_outside_area(building: PlacedBuilding) -> void:
	for cell: Vector2i in _reserved.keys():
		if _reserved[cell].workplace == building and not building.is_in_work_area(cell):
			_reserved.erase(cell)


## True if the work area has nodes and colleagues have claimed them all.
func all_claimed(building: PlacedBuilding) -> bool:
	return free_in_range(building).is_empty() and building.work_area_cells().any(is_node)


## Nodes inside a building's work area that nobody has claimed.
func free_in_range(building: PlacedBuilding) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in building.work_area_cells():
		if is_node(cell) and not _reserved.has(cell):
			result.append(cell)
	return result


## The free node in the building's work area that is cheapest to walk next to from `from`,
## as {"cell": node tile, "path": tiles to a tile beside it}. Empty if there is none.
## Nodes are tried nearest first; the search stops once even a straight walk to the next
## node would cost more than the best route found (no route is cheaper than that).
func find_nearest(building: PlacedBuilding, from: Vector2i) -> Dictionary:
	var candidates := free_in_range(building)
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
