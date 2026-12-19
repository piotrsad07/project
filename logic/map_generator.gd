class_name MapGenerator
extends RefCounted
## Turns MapSettings into MapData. Uses only the seed for randomness,
## so the same settings always give the same map.


static func generate(settings: MapSettings) -> MapData:
	var map := MapData.new(settings.width, settings.height)
	var forest_noise := _make_noise(settings.map_seed, settings.forest_frequency)
	# A different seed for stone so stone patches don't line up with forests.
	var stone_noise := _make_noise(settings.map_seed + 1, settings.stone_frequency)
	var rng := RandomNumberGenerator.new()
	rng.seed = settings.map_seed

	for y in settings.height:
		for x in settings.width:
			map.set_tile(x, y, _pick_tile(settings, forest_noise, stone_noise, rng, x, y))
	_place_bushes(map, settings)
	return map


## Small berry bush clusters on grass near forest edges. It has its own random numbers
## (seed + 2), so trees and stone are exactly where they were before bushes existed.
static func _place_bushes(map: MapData, settings: MapSettings) -> void:
	if settings.bush_density <= 0.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = settings.map_seed + 2
	var starts: Array[Vector2i] = []
	for y in map.height:
		for x in map.width:
			var roll: float = rng.randf()   # always drawn, like the tiles above
			if roll < settings.bush_density and _near_tree(map, x, y, settings.bush_edge_distance):
				starts.append(Vector2i(x, y))
	for start in starts:
		_fill_cluster(map, settings, rng, start)


## True if the tile is grass and a tree stands within `distance` tiles.
static func _near_tree(map: MapData, x: int, y: int, distance: int) -> bool:
	if map.get_tile(x, y) != MapData.Tile.GRASS:
		return false
	for dy in range(-distance, distance + 1):
		for dx in range(-distance, distance + 1):
			if map.in_bounds(x + dx, y + dy) and map.get_tile(x + dx, y + dy) == MapData.Tile.TREE:
				return true
	return false


## Bushes on the grass tiles around `start` (and on it), each with `bush_fill_chance`.
static func _fill_cluster(map: MapData, settings: MapSettings, rng: RandomNumberGenerator, start: Vector2i) -> void:
	var radius := settings.bush_cluster_radius
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var cell := start + Vector2i(dx, dy)
			var roll: float = rng.randf()
			if map.in_bounds(cell.x, cell.y) and map.get_tile(cell.x, cell.y) == MapData.Tile.GRASS \
					and (cell == start or roll < settings.bush_fill_chance):
				map.set_tile(cell.x, cell.y, MapData.Tile.BERRY_BUSH)


static func _pick_tile(settings: MapSettings, forest_noise: FastNoiseLite,
		stone_noise: FastNoiseLite, rng: RandomNumberGenerator, x: int, y: int) -> MapData.Tile:
	# Always draw a random number so every tile uses the RNG the same way.
	var tree_roll: float = rng.randf()
	if stone_noise.get_noise_2d(x, y) > settings.stone_threshold:
		return MapData.Tile.STONE
	if forest_noise.get_noise_2d(x, y) > settings.forest_threshold and tree_roll < settings.tree_density:
		return MapData.Tile.TREE
	return MapData.Tile.GRASS


static func _make_noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = noise_seed
	noise.frequency = frequency
	return noise
