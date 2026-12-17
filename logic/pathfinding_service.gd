class_name PathfindingService
extends RefCounted
## Finds the cheapest walking route between two tiles.
## Wraps Godot's AStarGrid2D. Every tile has a weight (its movement cost):
## roads are cheap, grass is dearer, trees are slow, and buildings, stone
## and water are solid. It listens to the game state, so a new road or
## building changes the routes straight away.

var _state: GameState
var _terrain: TerrainCatalog
var _grid: AStarGrid2D = AStarGrid2D.new()


func _init(state: GameState, terrain_catalog: TerrainCatalog) -> void:
	_state = state
	_terrain = terrain_catalog
	_grid.region = Rect2i(0, 0, state.map.width, state.map.height)
	_grid.cell_size = Vector2.ONE
	# Up, down, left, right only: roads connect that way too.
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_grid.update()
	for y in state.map.height:
		for x in state.map.width:
			_refresh_tile(Vector2i(x, y))
	state.building_placed.connect(_on_building_placed)
	state.road_placed.connect(_on_road_placed)


## The cheapest route from `from` to `to`, including both ends, as a list of tiles.
## Empty if either end is solid or off the map, or if no route exists.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not _grid.is_in_boundsv(from) or not _grid.is_in_boundsv(to):
		return result
	if _grid.is_point_solid(from) or _grid.is_point_solid(to):
		return result
	result.assign(_grid.get_id_path(from, to))
	return result


## True if something can walk on this tile.
func is_walkable(cell: Vector2i) -> bool:
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


## Cost of stepping onto this tile. 0 if the tile is solid or off the map.
func get_cost(cell: Vector2i) -> float:
	if not is_walkable(cell):
		return 0.0
	return _grid.get_point_weight_scale(cell)


## Total cost of a route: the sum of the costs of every tile after the first.
func path_cost(path: Array[Vector2i]) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		total += get_cost(path[i])
	return total


func _on_building_placed(building: PlacedBuilding) -> void:
	for cell in building.cells():
		_refresh_tile(cell)


func _on_road_placed(cell: Vector2i, _road: RoadDef) -> void:
	_refresh_tile(cell)


## Works out the weight and solidity of one tile from the current game state.
func _refresh_tile(cell: Vector2i) -> void:
	if _state.building_at(cell) != null:
		_grid.set_point_solid(cell, true)
		return
	var road := _state.road_at(cell)
	if road != null:
		_grid.set_point_solid(cell, false)
		_grid.set_point_weight_scale(cell, road.movement_cost)
		return
	var terrain := _terrain.find(_state.map.get_tile(cell.x, cell.y))
	if terrain == null or not terrain.walkable:
		_grid.set_point_solid(cell, true)
		return
	_grid.set_point_solid(cell, false)
	_grid.set_point_weight_scale(cell, terrain.movement_cost)
