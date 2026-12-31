class_name PathfindingService
extends RefCounted
## Finds the cheapest walking route between two tiles.
## Wraps Godot's AStarGrid2D. Every tile has a weight (its movement cost):
## roads are cheap, grass is dearer, and buildings (except walk-over ones like log piles), trees, stone
## and water are solid. Moves go in eight directions. It listens to the game state, so a new road or
## building changes the routes straight away.

var _state: GameState
var _terrain: TerrainCatalog
var _grid: WeightedGrid = WeightedGrid.new()
## Which walkable tiles are joined, so a search with no way through ends at once instead of
## trying every tile first.
var _regions: WalkRegions = WalkRegions.new()
## Speed multiplier of worn grass tiles (set by PathWearSystem). A tile missing here is plain.
var _wear_speed: Dictionary[Vector2i, float] = {}
## Ground heights, so slopes slow walkers (null = flat ground).
var _heights: TerrainHeight
var _slope_slowdown: float = 0.0
## True for raiders' routes: gates are shut to them.
var _shut_gates: bool


func _init(state: GameState, catalog: TerrainCatalog, shut_gates: bool = false) -> void:
	_state = state
	_shut_gates = shut_gates
	if shut_gates:
		state.construction_finished.connect(_on_construction_finished)
	_terrain = catalog
	_grid.region = state.map.rect()
	_grid.cell_size = Vector2.ONE
	# Eight directions, but a diagonal step needs both tiles beside it to be free,
	# so routes never squeeze past the corner of a building.
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.min_weight = _cheapest_terrain_weight()
	_grid.update()
	_regions.setup(_grid)
	_refresh_all()
	state.world_cell_merged.connect(_on_world_cell_merged)
	state.site_orders_changed.connect(_on_building_placed)   # a started plan now blocks
	state.building_placed.connect(_on_building_placed)
	state.road_placed.connect(_on_road_placed)
	state.road_removed.connect(_on_road_removed)
	state.building_removed.connect(_on_building_removed)
	state.building_moved.connect(_on_building_moved)
	state.tile_changed.connect(_refresh_tile)


## The cheapest route from `from` to `to`, including both ends, as a list of tiles.
## Empty if either end is solid or off the map, or if no route exists.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not _grid.is_in_boundsv(from) or not _grid.is_in_boundsv(to):
		return result
	if _grid.is_point_solid(from) or _grid.is_point_solid(to):
		return result
	if not _regions.connected(from, to):
		return result
	result.assign(_grid.get_id_path(from, to))
	return result


## True if something can walk on this tile.
## True if both tiles are walkable and there is a way between them.
func connected(from: Vector2i, to: Vector2i) -> bool:
	return is_walkable(from) and is_walkable(to) and _regions.connected(from, to)


func is_walkable(cell: Vector2i) -> bool:
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


## Weight of stepping onto this tile: 1 / speed multiplier (grass 1.0, road about 0.89).
## 0 if the tile is solid or off the map.
func get_cost(cell: Vector2i) -> float:
	if not is_walkable(cell):
		return 0.0
	return _grid.get_point_weight_scale(cell)


## How fast a unit moves on this tile compared with grass: the speed_multiplier
## of the road on it, or of the terrain (grass 1.0, road 1.12, trees 0.5).
## Returns 0.0 on solid tiles and off the map.
func speed_factor(cell: Vector2i) -> float:
	if not is_walkable(cell):
		return 0.0
	var road := _state.road_at(cell)
	if road != null:
		return road.speed_multiplier / _slope_factor(cell)
	if _wear_speed.has(cell) and _is_open_grass(cell):
		return _wear_speed[cell] / _slope_factor(cell)
	return _terrain.find(_state.map.get_tile(cell.x, cell.y)).speed_multiplier / _slope_factor(cell)


## Makes slopes slow walkers: speed is divided by 1 + slowdown x the tile's rise in metres.
func set_slopes(heights: TerrainHeight, slowdown: float) -> void:
	_heights = heights
	_slope_slowdown = slowdown
	_refresh_all()


## How many times dearer a tile is because of its slope (1.0 on flat ground).
func _slope_factor(cell: Vector2i) -> float:
	if _heights == null or _heights.is_flat():
		return 1.0
	return 1.0 + _slope_slowdown * _heights.steepness(cell)


## The free tiles that touch a building's footprint (the places a worker can stand to use it).
func border_cells(building: PlacedBuilding) -> Array[Vector2i]:
	var inside := building.cells()
	var result: Array[Vector2i] = []
	for cell in inside:
		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + offset
			if not inside.has(next) and not result.has(next) and is_walkable(next):
				result.append(next)
	return result


## True if workers can stand on the building's entrance tile (it isn't stone, water or
## another building). A building whose entrance is blocked can't be reached at all.
func is_entrance_open(building: PlacedBuilding) -> bool:
	return is_walkable(building.entrance_cell())


## True if a tile can't be left: none of the four tiles beside it is walkable.
func is_boxed_in(cell: Vector2i) -> bool:
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if is_walkable(cell + offset):
			return false
	return true


## The cheapest route from a tile to the building's entrance tile (the tile just outside its
## door), so workers use the door and not the nearest wall. Just [from] if already standing
## there. Empty if the entrance is blocked or there is no way.
func find_path_to_building(from: Vector2i, building: PlacedBuilding) -> Array[Vector2i]:
	var entrance := building.entrance_cell()
	if not is_walkable(entrance):
		return []
	if from == entrance:
		return [from]
	return find_path(from, entrance)


## Walking cost from one building's entrance to another's (-1.0 if there is no way, for
## instance when either entrance is blocked).
func building_route_cost(from_building: PlacedBuilding, to_building: PlacedBuilding) -> float:
	if not is_entrance_open(from_building):
		return -1.0
	var path := find_path_to_building(from_building.entrance_cell(), to_building)
	if path.is_empty():
		return -1.0
	return path_cost(path)


## The walkable tile nearest to `cell` (the tile itself if it is walkable), found by
## searching in widening rings. Returns null if there is none within `max_radius` tiles.
func nearest_walkable(cell: Vector2i, max_radius: int = 30) -> Variant:
	if is_walkable(cell):
		return cell
	for radius in range(1, max_radius + 1):
		var best: Variant = null
		var best_distance := INF
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var candidate := cell + Vector2i(dx, dy)
				var distance := Vector2(dx, dy).length_squared()
				if is_walkable(candidate) and distance < best_distance:
					best = candidate
					best_distance = distance
		if best != null:
			return best
	return null


## Total cost of a route: each step costs the weight of the tile it enters,
## times the square root of 2 for a diagonal step (the same sum the search uses).
func path_cost(path: Array[Vector2i]) -> float:
	var total := 0.0
	for i in range(1, path.size()):
		var step := path[i] - path[i - 1]
		var length := sqrt(2.0) if step.x != 0 and step.y != 0 else 1.0
		total += get_cost(path[i]) * length
	return total


## The map grew: the grid covers the new tiles too (the new ground is solid until its tiles are read).
func _on_world_cell_merged(_cell: Vector2i) -> void:
	_grid.region = _state.map.rect()
	_grid.update()
	_regions.mark_changed()   # a new grid starts all open
	_refresh_all()


func _refresh_all() -> void:
	var area := _state.map.rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			_refresh_tile(Vector2i(x, y))


func _on_building_placed(building: PlacedBuilding) -> void:
	for cell in building.cells():
		_refresh_tile(cell)


func _on_construction_finished(building: PlacedBuilding, _site: ConstructionSite) -> void:
	_on_building_placed(building)


## Opens one tile (a wall broken in a simulated fight); refresh_cell() puts it back.
func open_cell(cell: Vector2i) -> void:
	_set_solid(cell, false)


func refresh_cell(cell: Vector2i) -> void:
	_refresh_tile(cell)


func _on_building_removed(building: PlacedBuilding) -> void:
	for cell in building.cells():
		_refresh_tile(cell)


func _on_building_moved(building: PlacedBuilding, old_cells: Array[Vector2i]) -> void:
	for cell in old_cells + building.cells():
		_refresh_tile(cell)


func _on_road_placed(cell: Vector2i, _road: RoadDef) -> void:
	_refresh_tile(cell)


func _on_road_removed(cell: Vector2i, _road: RoadDef) -> void:
	_refresh_tile(cell)


## Works out the weight and solidity of one tile from the current game state.
func _refresh_tile(cell: Vector2i) -> void:
	var building := _state.building_at(cell)
	if building != null and not building.is_planned() and (building.type.solid
			or _shut_gates and building.type.is_gate and not building.is_under_construction()):
		_set_solid(cell, true)
		return
	var road := _state.road_at(cell)
	if road != null:
		_set_solid(cell, false)
		_grid.set_point_weight_scale(cell, road.weight() * _slope_factor(cell))
		# Keep the search's distance guess from ever being higher than a real step.
		_grid.min_weight = minf(_grid.min_weight, road.weight())
		return
	var terrain := _terrain.find(_state.map.get_tile(cell.x, cell.y))
	if terrain == null or not terrain.walkable:
		_set_solid(cell, true)
		return
	_set_solid(cell, false)
	var weight := terrain.weight()
	if _wear_speed.has(cell) and _is_open_grass(cell):
		weight = 1.0 / _wear_speed[cell]
		_grid.min_weight = minf(_grid.min_weight, weight)
	_grid.set_point_weight_scale(cell, weight * _slope_factor(cell))


## Blocks or frees a tile in the grid, and remembers that the joined areas may have changed.
func _set_solid(cell: Vector2i, solid: bool) -> void:
	if _grid.is_point_solid(cell) != solid:
		_grid.set_point_solid(cell, solid)
		_regions.mark_changed()


## The lowest weight of any walkable terrain (the starting guess for the search).
func _cheapest_terrain_weight() -> float:
	var cheapest := 1.0
	for terrain in _terrain.terrains:
		if terrain.walkable:
			cheapest = minf(cheapest, terrain.weight())
	return cheapest


## Sets how fast units walk on a worn grass tile (1.0 = plain grass again). The weight
## becomes 1 / multiplier, just like roads, so travel time and routes agree.
## Only open grass can be worn: anything else ignores this.
func set_wear_speed(cell: Vector2i, multiplier: float) -> void:
	if is_equal_approx(multiplier, 1.0):
		_wear_speed.erase(cell)
	else:
		_wear_speed[cell] = multiplier
	_refresh_tile(cell)


## The speed multiplier set by wear on a tile (1.0 if none).
func wear_speed(cell: Vector2i) -> float:
	return _wear_speed.get(cell, 1.0)


## True for a grass tile with no building or road on it.
func _is_open_grass(cell: Vector2i) -> bool:
	return _state.is_tile_buildable(cell)


## The cheapest route from a tile to one of the four tiles beside `cell` (for working at
## something solid, like chopping a tree). Ends on that tile; [from] if already standing on
## one. Empty if none of them can be reached.
func find_path_next_to(from: Vector2i, cell: Vector2i) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var best_cost := INF
	for offset in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var stand: Vector2i = cell + offset
		if stand == from and is_walkable(from):
			return [from]
		var path := find_path(from, stand)
		if path.is_empty():
			continue
		var cost := path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = path
	return best


## True if there would be a route from `from` to `to` with the `blocked` tiles solid too (would
## a new building cut this route?). The grid is put back as it was.
func has_path_around(from: Vector2i, to: Vector2i, blocked: Array[Vector2i]) -> bool:
	return not _path_around(from, to, blocked).is_empty()


## The length in tiles of the route from `from` to `to` with the `blocked` tiles solid too
## (a diagonal step counts as 1.41). -1.0 if there is no way. The grid is put back as it was.
func walk_length_around(from: Vector2i, to: Vector2i, blocked: Array[Vector2i]) -> float:
	var path := _path_around(from, to, blocked)
	if path.is_empty():
		return -1.0
	var total := 0.0
	for i in range(1, path.size()):
		total += Vector2(path[i] - path[i - 1]).length()
	return total


func _path_around(from: Vector2i, to: Vector2i, blocked: Array[Vector2i]) -> Array[Vector2i]:
	# Work the areas out before blocking: blocking only cuts ways, so "not joined" stays true.
	_regions.update()
	var closed: Array[Vector2i] = []
	for cell in blocked:
		if is_walkable(cell):
			_grid.set_point_solid(cell, true)
			closed.append(cell)
	var path := find_path(from, to)
	for cell in closed:
		_grid.set_point_solid(cell, false)
	return path


## The lowest weight any tile can have (no route step is cheaper than this per tile).
func min_weight() -> float:
	return _grid.min_weight


## The terrain rules this service reads (e.g. which tiles hold trees).
func terrain_catalog() -> TerrainCatalog:
	return _terrain
