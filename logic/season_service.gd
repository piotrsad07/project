class_name SeasonService
extends RefCounted
## Works out the season from the game clock's total hours (so saves need nothing extra).
## It keeps no reference to the clock: every question takes `total_hours`.
## With no catalog (or an empty one) there are no seasons: season null, growth x1.
## GameClock owns one (`GameClock.seasons`) and offers the short forms (clock.season()...).

var catalog: SeasonCatalog
var hours_per_day: int = 24
## Days of the year already over when the game began (0 = it began with the first season).
## Saved with the clock. Day numbers don't move: only the season and the year do.
var offset_days: int = 0


func _init(season_catalog: SeasonCatalog = null, day_hours: int = 24) -> void:
	catalog = season_catalog
	hours_per_day = day_hours


## True if there is at least one season.
func has_seasons() -> bool:
	return catalog != null and catalog.days_per_year() > 0


## Makes day 1 the first day of this season. An empty or unknown id means the first season.
func start_in(season_id: StringName) -> void:
	offset_days = 0
	if not has_seasons() or season_id == &"":
		return
	var days := 0
	for season in catalog.seasons:
		if season == null:
			continue
		if season.id == season_id:
			offset_days = days
			return
		days += season.length_days


## Days from today to the first day of that season (a whole year if it starts today), or -1 if
## there is no such season.
func days_until(season_id: StringName, total_hours: float) -> int:
	if not has_seasons():
		return -1
	var start := 0
	for season in catalog.seasons:
		if season == null:
			continue
		if season.id == season_id:
			var year := catalog.days_per_year()
			var today := (_day_number(total_hours) - 1 + offset_days) % year
			var left := posmod(start - today, year)
			return year if left == 0 else left
		start += season.length_days
	return -1


## Index (0 = first season) of the season at that time, or -1 with no seasons.
func season_index_at(total_hours: float) -> int:
	if not has_seasons():
		return -1
	return _locate(total_hours)[0]


## The season at that time, or null with no seasons.
func season_at(total_hours: float) -> SeasonDef:
	var index := season_index_at(total_hours)
	return null if index < 0 else catalog.seasons[index]


## Day within the current season, starting at 1 (the day number with no seasons).
func day_in_season_at(total_hours: float) -> int:
	if not has_seasons():
		return _day_number(total_hours)
	return _locate(total_hours)[1] + 1


## The year, starting at 1 (always 1 with no seasons).
func year_at(total_hours: float) -> int:
	if not has_seasons():
		return 1
	return int(float(_day_number(total_hours) - 1 + offset_days) / float(catalog.days_per_year())) + 1


## The season's growth multiplier (1.0 with no seasons).
func growth_multiplier_at(total_hours: float) -> float:
	var season := season_at(total_hours)
	return 1.0 if season == null else season.growth_multiplier


## The day number at that time, from 1.
func _day_number(total_hours: float) -> int:
	return int(floor(total_hours / hours_per_day)) + 1


## [season index, zero-based day inside the season] for the day at that time.
func _locate(total_hours: float) -> Array[int]:
	var day_of_year := (_day_number(total_hours) - 1 + offset_days) % catalog.days_per_year()
	for i in range(catalog.seasons.size()):
		var season := catalog.seasons[i]
		if season == null:
			continue
		if day_of_year < season.length_days:
			return [i, day_of_year]
		day_of_year -= season.length_days
	return [0, 0]
