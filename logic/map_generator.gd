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
	return map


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
