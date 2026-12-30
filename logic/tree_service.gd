class_name TreeService
extends HarvestNodeService
## The trees on the map, for woodcutters: which tiles hold a tree (TerrainDef.tree). The
## search and the claims (so two woodcutters never chop the same tree) come from
## HarvestNodeService. Chopping turns the tree into a stump and leaves a log pile on it.


## Says a tree is someone else's (ClearingService sets it: a tree being cleared).
var taken_elsewhere: Callable = Callable()


## The tree on this tile, or null if there is none.
func tree_at(cell: Vector2i) -> TreeDef:
	if not _state.is_on_map(cell):
		return null
	var terrain := _service.terrain_catalog().find(_state.map.get_tile(cell.x, cell.y))
	return terrain.tree if terrain != null else null


func holds(cell: Vector2i) -> bool:
	return tree_at(cell) != null


func is_node(cell: Vector2i) -> bool:
	if tree_at(cell) == null or _state.grove.has(cell) or _state.region.claims(cell):
		return false   # woodcutters never take the sacred grove
	return not (taken_elsewhere.is_valid() and taken_elsewhere.call(cell))


## A woodcutter is busy with a tree while walking to it or chopping it.
func is_claim_active(worker: Worker, cell: Vector2i) -> bool:
	var busy := worker.state == Worker.State.TO_TREE or worker.state == Worker.State.CHOPPING
	return busy and worker.tree_cell == cell


## Trees inside a building's work radius that nobody has claimed.
func free_trees_in_range(building: PlacedBuilding) -> Array[Vector2i]:
	return free_in_range(building)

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


## Chops a tree: the tile becomes the tree's stump, and a log pile holding its wood appears on
## it, owned by `owner`, with its entrance on `stand` (the tile the woodcutter stands on).
## Returns the pile (null if the tile held no tree).
func chop(cell: Vector2i, stand: Vector2i, owner: Worker) -> PlacedBuilding:
	var tree := tree_at(cell)
	if tree == null:
		return null
	_reserved.erase(cell)
	_state.set_tile(cell, tree.stump_tile)
	var amount := roundi(tree.wood_amount * owner.stat(Stats.YIELD)) if owner != null else tree.wood_amount
	var goods: Dictionary[ResourceDef, int] = {tree.yields: maxi(amount, 1)}
	_state.ledger.record_all(DailyLedger.MADE, goods)
	if owner != null:
		ProducedGoods.record(_state, owner.workplace, owner, tree.yields, goods[tree.yields])
	return _state.add_pile(tree.pile_type, cell, _rotation_towards(tree.pile_type, cell, stand), goods, owner)


## Makes sure a woodcutter at `from` can walk to its log pile. When the pile's door is cut off
## (a tree grew on it), the pile is turned so its door faces a side that can be reached.
## False if no side can.
func open_pile_door(pile: PlacedBuilding, from: Vector2i) -> bool:
	if not _service.find_path_to_building(from, pile).is_empty():
		return true
	var old := pile.rotation_degrees
	for rotation in Footprint.VALID_ROTATIONS:
		pile.rotation_degrees = rotation
		if not _service.find_path_to_building(from, pile).is_empty():
			return true
	pile.rotation_degrees = old
	return false


## The rotation that puts a 1x1 pile's entrance on `stand` (0 if none does).
static func _rotation_towards(type: BuildingDef, cell: Vector2i, stand: Vector2i) -> int:
	for rotation in [0, 90, 180, 270]:
		if PlacedBuilding.new(type, cell, rotation).entrance_cell() == stand:
			return rotation
	return 0


static func _footprint_centre(type: BuildingDef, grid_position: Vector2i, rotation_degrees: int) -> Vector2:
	var size := Footprint.rotated_size(type.footprint, rotation_degrees)
	return Vector2(grid_position) + Vector2(size) / 2.0
