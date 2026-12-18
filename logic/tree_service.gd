class_name TreeService
extends RefCounted
## The trees on the map, for woodcutters: which tiles hold a tree (TerrainDef.tree), which
## trees are inside a building's work radius, which one is nearest to walk to, and who has
## claimed which tree, so two woodcutters never chop the same one. Chopping turns the tree into
## a stump and leaves a log pile on it.

var _state: GameState
var _service: PathfindingService
## Trees a woodcutter is walking to or chopping, and who that is.
var _reserved: Dictionary[Vector2i, Worker] = {}


func _init(state: GameState, service: PathfindingService) -> void:
	_state = state
	_service = service


## The tree on this tile, or null if there is none.
func tree_at(cell: Vector2i) -> TreeDef:
	if not _state.is_on_map(cell):
		return null
	var terrain := _service.terrain_catalog().find(_state.map.get_tile(cell.x, cell.y))
	return terrain.tree if terrain != null else null


## True if a woodcutter has claimed this tree.
func is_reserved(cell: Vector2i) -> bool:
	return _reserved.has(cell)


## Who has claimed this tree (null if nobody).
func reserved_by(cell: Vector2i) -> Worker:
	return _reserved.get(cell)


## Claims a tree for a worker. False if it is not a tree or someone else has it.
func reserve(cell: Vector2i, worker: Worker) -> bool:
	if tree_at(cell) == null or (_reserved.has(cell) and _reserved[cell] != worker):
		return false
	_reserved[cell] = worker
	return true


## Gives up the claim on a tree.
func release(cell: Vector2i) -> void:
	_reserved.erase(cell)


## Drops claims whose woodcutter is no longer going to that tree or chopping it (it was
## unassigned, its building was demolished, or there was no way to the tree any more).
func release_stale() -> void:
	for cell in _reserved.keys():
		var worker: Worker = _reserved[cell]
		var busy := worker.state == Worker.State.TO_TREE or worker.state == Worker.State.CHOPPING
		if worker.workplace == null or not busy or worker.tree_cell != cell:
			_reserved.erase(cell)


## Gives up every claim of this building's workers on a tree outside its work area.
func release_outside_area(building: PlacedBuilding) -> void:
	for cell: Vector2i in _reserved.keys():
		if _reserved[cell].workplace == building and not building.is_in_work_area(cell):
			_reserved.erase(cell)


## True if the tile is inside the work radius of a building of this type placed here: the
## distance from the middle of the footprint to the middle of the tile is at most work_radius.
static func in_work_radius(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int, cell: Vector2i) -> bool:
	var centre := _footprint_centre(type, grid_position, rotation_degrees)
	var tile_centre := Vector2(cell) + Vector2(0.5, 0.5)
	return centre.distance_to(tile_centre) <= type.work_radius


## Every tile inside the work radius of a building of this type placed here (for drawing it).
static func work_area(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var centre := _footprint_centre(type, grid_position, rotation_degrees)
	var reach := type.work_radius + 1
	for y in range(floori(centre.y) - reach, floori(centre.y) + reach + 1):
		for x in range(floori(centre.x) - reach, floori(centre.x) + reach + 1):
			if in_work_radius(type, grid_position, rotation_degrees, Vector2i(x, y)):
				result.append(Vector2i(x, y))
	return result


## Trees inside a building's work radius that nobody has claimed.
func free_trees_in_range(building: PlacedBuilding) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in building.work_area_cells():
		if tree_at(cell) != null and not _reserved.has(cell):
			result.append(cell)
	return result


## The free tree in the building's work radius that is cheapest to walk next to from `from`,
## as {"cell": tree tile, "path": tiles to a tile beside it}. Empty if there is none.
## Trees are tried nearest first; the search stops once even a straight walk to the next
## tree would cost more than the best route found (no route is cheaper than that).
func find_nearest(building: PlacedBuilding, from: Vector2i) -> Dictionary:
	var candidates := free_trees_in_range(building)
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


## Chops a tree: the tile becomes the tree's stump, and a log pile holding its wood appears on
## it, owned by `owner`, with its entrance on `stand` (the tile the woodcutter stands on).
## Returns the pile (null if the tile held no tree).
func chop(cell: Vector2i, stand: Vector2i, owner: Worker) -> PlacedBuilding:
	var tree := tree_at(cell)
	if tree == null:
		return null
	_reserved.erase(cell)
	_state.set_tile(cell, tree.stump_tile)
	var goods: Dictionary[ResourceDef, int] = {tree.yields: tree.wood_amount}
	return _state.add_pile(tree.pile_type, cell, _rotation_towards(tree.pile_type, cell, stand), goods, owner)


## The rotation that puts a 1x1 pile's entrance on `stand` (0 if none does).
static func _rotation_towards(type: BuildingDef, cell: Vector2i, stand: Vector2i) -> int:
	for rotation in [0, 90, 180, 270]:
		if PlacedBuilding.new(type, cell, rotation).entrance_cell() == stand:
			return rotation
	return 0


static func _footprint_centre(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int) -> Vector2:
	var size := Footprint.rotated_size(type.footprint, rotation_degrees)
	return Vector2(grid_position) + Vector2(size) / 2.0
