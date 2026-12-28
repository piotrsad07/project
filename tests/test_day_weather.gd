extends SceneTree
## Day and night, and the weather: GameClock.is_night, WeatherService, work speed.

var _failed := 0


func _init() -> void:
	var clock := GameClock.new(load("res://data/game_clock.tres"))
	var catalog: WeatherCatalog = load("res://data/weather_catalog.tres")
	_check(not clock.is_night(), "06:00 is day")
	clock.total_hours = 21.0
	_check(clock.is_night(), "21:00 is night")
	_check(WeatherService.on_day(catalog, clock, 1).id == &"clear", "day 1 is clear")
	for day in range(2, catalog.calm_days + 1):
		_check(not WeatherService.on_day(catalog, clock, day).is_severe, "no storm on calm day %d" % day)
	_check(WeatherService.on_day(catalog, clock, 5) == WeatherService.on_day(catalog, clock, 5), "same day, same weather")
	var seen := {}
	for day in range(1, 200):
		var weather := WeatherService.on_day(catalog, clock, day)
		var season := clock.seasons.season_at((day - 1) * 24.0)
		_check(weather.seasons.is_empty() or weather.seasons.has(season.id), "%s fits %s" % [weather.id, season.id])
		seen[weather.id] = true
	_check(seen.size() == 4, "all four kinds happen (%s)" % [seen.keys()])
	var worker := Worker.new(load("res://data/units/worker.tres"), null, Vector2i.ZERO)
	worker.environment_multiplier = 0.0
	_check(worker.work_progress(1.0) == 0.0, "a sleeping worker does no work")
	print("FAILED: %d" % _failed if _failed > 0 else "test_day_weather PASSED")
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)
