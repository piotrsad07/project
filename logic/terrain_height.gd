class_name TerrainHeight
extends RefCounted
## How high the ground is: gentle hills and dips. Worked out from the map settings and the
## place in the world only, so it is never saved and neighbouring world cells meet exactly.
## Heights are kept at tile corners, in metres. The ground is flat (0 m) around the start and
## along water. With `hill_height` 0 the whole world is flat.

## How many tiles from water the ground is back to its full height.
const WATER_RAMP := 5

var _settings: MapSettings
var _noise: FastNoiseLite
var _corners: Dictionary[Vector2i, float] = {}
## The water of each world cell, made when first needed.
var _water: Dictionary[Vector2i, MapData] = {}


func _init(settings: MapSettings) -> void:
	_settings = settings
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.seed = settings.map_seed + 10
	_noise.frequency = settings.hill_frequency


func is_flat() -> bool:
	return _settings.hill_height <= 0.0


## Height of the top-left corner of the tile at `corner`.
func corner_height(corner: Vector2i) -> float:
	if is_flat():
		return 0.0
	if not _corners.has(corner):
		var raw := _noise.get_noise_2d(corner.x, corner.y) * _settings.hill_height
		var start := _start_factor(corner)
		_corners[corner] = 0.0 if start <= 0.0 else raw * minf(start, _water_factor(corner))
	return _corners[corner]


## Height at a point in tile units (tile (3, 5) covers x 3 to 4 and y 5 to 6).
func height_at(units: Vector2) -> float:
	if is_flat():
		return 0.0
	var tile := Vector2i(units.floor())
	var part := units - Vector2(tile)
	var top := lerpf(corner_height(tile), corner_height(tile + Vector2i.RIGHT), part.x)
	var bottom := lerpf(corner_height(tile + Vector2i.DOWN), corner_height(tile + Vector2i.ONE), part.x)
	return lerpf(top, bottom, part.y)


## Metres between the lowest and the highest corner of a tile.
func steepness(cell: Vector2i) -> float:
	var heights := _tile_corners(cell)
	return heights.max() - heights.min()


## The lowest corner under a footprint, where a building stands so no side of it floats.
func lowest(cells: Rect2i) -> float:
	var low := INF
	for y in range(cells.position.y, cells.end.y + 1):
		for x in range(cells.position.x, cells.end.x + 1):
			low = minf(low, corner_height(Vector2i(x, y)))
	return low


## How much the ground rises per tile going east (x) and south (y), in metres.
func slope(cell: Vector2i) -> Vector2:
	var h := _tile_corners(cell)
	return Vector2(h[1] - h[0] + h[3] - h[2], h[2] - h[0] + h[3] - h[1]) / 2.0


## North-west, north-east, south-west, south-east.
func _tile_corners(cell: Vector2i) -> Array[float]:
	return [corner_height(cell), corner_height(cell + Vector2i.RIGHT),
			corner_height(cell + Vector2i.DOWN), corner_height(cell + Vector2i.ONE)]


func _start_factor(corner: Vector2i) -> float:
	var start := Vector2(_settings.width, _settings.height) / 2.0
	var flat := float(_settings.hill_flat_radius)
	return smoothstep(flat, flat + _settings.hill_ramp, Vector2(corner).distance_to(start))


## 0 on a corner that touches water, rising to 1 WATER_RAMP tiles away.
func _water_factor(corner: Vector2i) -> float:
	var nearest := float(WATER_RAMP)
	for dy in range(-WATER_RAMP - 1, WATER_RAMP + 1):
		for dx in range(-WATER_RAMP - 1, WATER_RAMP + 1):
			# Distance from the corner to the closest point of that tile.
			var distance := Vector2(maxi(maxi(dx, -dx - 1), 0), maxi(maxi(dy, -dy - 1), 0)).length()
			if distance < nearest and _is_water(corner + Vector2i(dx, dy)):
				nearest = distance
	return smoothstep(0.0, float(WATER_RAMP), nearest)


func _is_water(tile: Vector2i) -> bool:
	var size := Vector2i(_settings.width, _settings.height)
	var cell := Vector2i(floori(float(tile.x) / size.x), floori(float(tile.y) / size.y))
	if not _water.has(cell):
		var cell_settings := _settings.duplicate() as MapSettings
		cell_settings.world_cell = cell
		_water[cell] = MapGenerator.water_map(cell_settings)
	var local := tile - cell * size
	var tile_kind := _water[cell].get_tile(local.x, local.y)
	return tile_kind == MapData.Tile.WATER or tile_kind == MapData.Tile.FORD
