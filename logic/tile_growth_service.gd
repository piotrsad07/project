class_name TileGrowthService
extends RefCounted
## Tiles that turn into something else after a while, driven by the game clock's time:
## saplings become trees (`TerrainDef.sapling_of`) and picked berry bushes become full again
## (`TerrainDef.regrows_of`). Any tile whose TerrainDef has a growth time starts a timer; when
## it runs out the tile becomes `TerrainDef.grown_tile()`. A worker standing on the tile makes
## it wait. It also owns the planting spots foresters claim (`spots`). WorkplaceSystem ticks
## it with game time, so pausing stops growth and faster speeds speed it up. The timers also run
## at the season's growth multiplier (`clock.growth_multiplier()`): nothing grows in winter,
## summer is faster, and with no seasons the multiplier is 1.0.

## Where foresters may plant, and who has claimed which spot.
var spots: PlantingSpots

var _state: GameState
var _service: PathfindingService
## Seconds left for each growing tile.
var _time_left: Dictionary[Vector2i, float] = {}
## The tile each growing tile becomes.
var _grows_into: Dictionary[Vector2i, int] = {}


func _init(game_state: GameState, pathfinding: PathfindingService) -> void:
	_state = game_state
	_service = pathfinding
	spots = PlantingSpots.new(game_state, pathfinding)
	_state.tile_changed.connect(_on_tile_changed)
	_find_existing()


## Time passes: stale spot claims are dropped and tiles grow. A grown tile changes, unless a
## worker stands on it (then it waits and tries again next tick).
func tick(delta: float) -> void:
	spots.release_stale()
	var growth_delta := delta * _state.clock.growth_multiplier()
	var grown: Array[Vector2i] = []
	for cell: Vector2i in _time_left.keys():
		_time_left[cell] = maxf(_time_left[cell] - growth_delta, 0.0)
		if _time_left[cell] <= 0.0 and not _has_unit_on(cell):
			grown.append(cell)
	# Changing tiles after the loop: set_tile sends tile_changed, which edits the timers.
	for cell in grown:
		_grow(cell)


## True if something is growing on this tile (a sapling or an empty bush).
func is_growing(cell: Vector2i) -> bool:
	return _time_left.has(cell)


## Seconds until the tile changes (0 if nothing is growing there).
func time_left(cell: Vector2i) -> float:
	return _time_left.get(cell, 0.0)


## Every running timer as [x, y, seconds_left] (JSON-safe, for saving).
func export_timers() -> Array:
	var result: Array = []
	for cell: Vector2i in _time_left:
		result.append([cell.x, cell.y, _time_left[cell]])
	return result


## Restores saved timers, only for tiles that already have one (load the tiles first).
func import_timers(entries: Array) -> void:
	for entry in entries:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if _time_left.has(cell):
			_time_left[cell] = float(entry[2])


## How many saplings are growing.
func sapling_count() -> int:
	return _count_of(MapData.Tile.SAPLING)


## How many empty berry bushes are regrowing.
func regrowing_bush_count() -> int:
	return _count_of(MapData.Tile.BERRY_BUSH_EMPTY)


## A tile changed: a new growing tile starts its timer; a tile that no longer grows is forgotten.
func _on_tile_changed(cell: Vector2i) -> void:
	var terrain := _service.terrain_catalog().find(_state.map.get_tile(cell.x, cell.y))
	var seconds := -1.0
	if terrain != null:
		seconds = terrain.growth_seconds(_state.clock.def.seconds_per_game_hour)
	if seconds < 0.0:
		_time_left.erase(cell)
		_grows_into.erase(cell)
	elif not _time_left.has(cell):
		_time_left[cell] = seconds
		_grows_into[cell] = terrain.grown_tile()


## The tile becomes what it grows into (tile_changed then forgets its timer).
func _grow(cell: Vector2i) -> void:
	if not _grows_into.has(cell):
		_time_left.erase(cell)
		return
	_state.set_tile(cell, _grows_into[cell] as MapData.Tile)


## Starts timers for tiles already on the map (saplings, empty bushes).
func _find_existing() -> void:
	var area := _state.map.rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			_on_tile_changed(Vector2i(x, y))


func _count_of(tile: MapData.Tile) -> int:
	var total := 0
	for cell: Vector2i in _time_left:
		if _state.map.get_tile(cell.x, cell.y) == tile:
			total += 1
	return total


## True if some worker stands on this tile.
func _has_unit_on(cell: Vector2i) -> bool:
	return _state.unit_tile_check.is_valid() and _state.unit_tile_check.call(cell)
