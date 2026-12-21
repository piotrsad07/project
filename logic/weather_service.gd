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


static func today(catalog: WeatherCatalog, clock: GameClock) -> WeatherDef:
	return on_day(catalog, clock, clock.day())
