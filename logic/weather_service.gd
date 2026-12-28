class_name WeatherService
extends RefCounted
## The weather of any day, worked out from the day number alone, so saves need nothing extra.


## The weather on that day, or null with no catalog. Day 1 is always the first (clear).
static func on_day(catalog: WeatherCatalog, clock: GameClock, day: int) -> WeatherDef:
	if catalog == null or catalog.weathers.is_empty():
		return null
	if day <= 1:
		return catalog.weathers[0]
	var season := clock.seasons.season_at(float(day - 1) * clock.def.hours_per_day)
	var choices := catalog.weathers.filter(func(weather: WeatherDef) -> bool:
		if weather.is_severe and day <= catalog.calm_days:
			return false
		return weather.seasons.is_empty() or (season != null and weather.seasons.has(season.id)))
	var total := 0
	for weather in choices:
		total += weather.weight
	if total <= 0:
		return catalog.weathers[0]
	var roll := rand_from_seed(day * 7919 + 17)[0] % total
	for weather in choices:
		roll -= weather.weight
		if roll < 0:
			return weather
	return catalog.weathers[0]


## True on a flood day: spring, with flooding weather today or yesterday.
static func is_flood_day(catalog: WeatherCatalog, clock: GameClock, day: int) -> bool:
	var season := clock.seasons.season_at(float(day - 1) * clock.def.hours_per_day)
	if season == null or season.id != &"spring":
		return false
	for past in [day, day - 1]:
		var weather := on_day(catalog, clock, past)
		if weather != null and weather.causes_flood:
			return true
	return false


## True if the tile is within `reach` tiles of water.
static func is_near_water(map: MapData, cell: Vector2i, reach: int) -> bool:
	return is_near(map, cell, reach, MapData.Tile.WATER)


## True if a tile of this kind is within `reach` tiles.
static func is_near(map: MapData, cell: Vector2i, reach: int, tile: MapData.Tile) -> bool:
	for y in range(cell.y - reach, cell.y + reach + 1):
		for x in range(cell.x - reach, cell.x + reach + 1):
			if map.in_bounds(x, y) and map.get_tile(x, y) == tile:
				return true
	return false


static func today(catalog: WeatherCatalog, clock: GameClock) -> WeatherDef:
	return on_day(catalog, clock, clock.day())
