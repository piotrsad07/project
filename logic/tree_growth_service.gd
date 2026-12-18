class_name TreeGrowthService
extends RefCounted
## Saplings growing into trees. Any tile whose TerrainDef has `sapling_of` starts a timer of
## that tree's grow_time_seconds; when it runs out the tile becomes the tree's planted_tile
## (a solid tree woodcutters can chop). A worker standing on the sapling makes it wait.
## It also owns the planting spots foresters claim (`spots`). WorkplaceSystem ticks it.

## Where foresters may plant, and who has claimed which spot.
var spots: PlantingSpots

var _state: GameState
var _service: PathfindingService
## Seconds left for each growing sapling.
var _time_left: Dictionary[Vector2i, float] = {}
## The tree each growing sapling becomes.
var _grows_into: Dictionary[Vector2i, TreeDef] = {}


func _init(game_state: GameState, pathfinding: PathfindingService) -> void:
	_state = game_state
	_service = pathfinding
	spots = PlantingSpots.new(game_state, pathfinding)
	_state.tile_changed.connect(_on_tile_changed)
	_find_existing_saplings()


## Time passes: stale spot claims are dropped and saplings grow. A grown sapling becomes its
## tree, unless a worker stands on it (then it waits and tries again next tick).
func tick(delta: float) -> void:
	spots.release_stale()
	var grown: Array[Vector2i] = []
	for cell: Vector2i in _time_left.keys():
		_time_left[cell] = maxf(_time_left[cell] - delta, 0.0)
		if _time_left[cell] <= 0.0 and not _has_unit_on(cell):
			grown.append(cell)
	# Changing tiles after the loop: set_tile sends tile_changed, which edits the timers.
	for cell in grown:
		_grow(cell)


## True if a sapling is growing on this tile.
func is_growing(cell: Vector2i) -> bool:
	return _time_left.has(cell)


## Seconds until the sapling on this tile becomes a tree (0 if none is growing there).
func time_left(cell: Vector2i) -> float:
	return _time_left.get(cell, 0.0)


## How many saplings are growing.
func sapling_count() -> int:
	return _time_left.size()


## A tile changed: a new sapling starts growing; a tile that is no longer a sapling is forgotten.
func _on_tile_changed(cell: Vector2i) -> void:
	var tree := _sapling_tree_at(cell)
	if tree == null:
		_time_left.erase(cell)
		_grows_into.erase(cell)
	elif not _time_left.has(cell):
		_time_left[cell] = tree.grow_time_seconds
		_grows_into[cell] = tree


## The tree a sapling on this tile grows into, or null if the tile is not a sapling.
func _sapling_tree_at(cell: Vector2i) -> TreeDef:
	var terrain := _service.terrain_catalog().find(_state.map.get_tile(cell.x, cell.y))
	return terrain.sapling_of if terrain != null else null


## The sapling becomes its tree (tile_changed then forgets its timer).
func _grow(cell: Vector2i) -> void:
	var tree: TreeDef = _grows_into.get(cell)
	if tree == null:
		_time_left.erase(cell)
		return
	_state.set_tile(cell, tree.planted_tile)


## Starts timers for saplings already on the map (e.g. a map made with some).
func _find_existing_saplings() -> void:
	for y in _state.map.height:
		for x in _state.map.width:
			_on_tile_changed(Vector2i(x, y))


## True if some worker stands on this tile.
func _has_unit_on(cell: Vector2i) -> bool:
	return _state.unit_tile_check.is_valid() and _state.unit_tile_check.call(cell)
