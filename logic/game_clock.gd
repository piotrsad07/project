class_name GameClock
extends RefCounted
## The game's time: days, hours and minutes, a pause switch and a speed. It has no nodes.
## Main gives it the real time that passed; it answers with the game time to simulate.

## A new hour started. `hour` is the hour of the day (0 to hours_per_day - 1).
signal hour_changed(hour: int)
## A new day started. The first day is day 1.
signal day_changed(day: int)
## The speed step changed (1 = normal).
signal speed_changed(step: float)
## A new season started (sent on the day change that begins it).
signal season_changed(season: SeasonDef)
## The game was paused or resumed.
signal paused_changed(is_paused: bool)

var def: GameClockDef
## Game hours since the start of day 1, 00:00 (so the game begins at `start_hour`).
var total_hours: float = 0.0
var paused: bool = false
## The chosen speed step (one of `def.speed_steps`).
var speed: float = 1.0
## Simulation slices still to play of the hour asked for while paused (see `forward_hour`).
var _forward_slices: int = 0
## Game time that was handed out but not yet given to the simulation (see `sim_steps`).
var _carry: float = 0.0


func _init(clock_def: GameClockDef = null) -> void:
	def = clock_def if clock_def != null else GameClockDef.new()
	total_hours = float(def.start_hour)
	seasons = SeasonService.new(def.season_catalog, def.hours_per_day)


## The current day, starting at 1.
func day() -> int:
	return int(floor(total_hours / def.hours_per_day)) + 1


## The hour of the day, 0 to hours_per_day - 1.
func hour() -> int:
	return int(floor(total_hours)) % def.hours_per_day


## The minute of the hour, 0 to 59.
func minute() -> int:
	return int(floor((total_hours - floor(total_hours)) * 60.0))


## True from sunset to sunrise.
func is_night() -> bool:
	var now := fposmod(total_hours, float(def.hours_per_day))
	return now < def.sunrise_hour or now >= def.sunset_hour


## "Day 1, 06:00".
func describe() -> String:
	return "Day %d, %02d:%02d" % [day(), hour(), minute()]


## Moves time on by `real_delta` real seconds and returns the game seconds to simulate:
## real time x speed, and 0 while paused (time then stands still too).
func advance(real_delta: float) -> float:
	if paused or real_delta <= 0.0:
		return 0.0
	var game_delta := real_delta * float(speed)
	pass_time(game_delta)
	return game_delta


## The simulation slices for `real_delta` real seconds, without moving the time yet: run each one
## with `pass_time(step)` just before simulating it, so the clock never runs ahead of the village
## and every speed gives the same result. Empty while paused.
func frame_steps(real_delta: float) -> Array[float]:
	if real_delta <= 0.0:
		return []
	if paused:
		return _forward_steps(real_delta)
	return sim_steps(real_delta * float(speed))


## Moves the time on by `game_seconds` and sends the new hours, days and seasons.
func pass_time(game_seconds: float) -> void:
	var old_hours := int(floor(total_hours))
	total_hours += game_seconds / def.seconds_per_game_hour
	# Adding many small slices must not leave a full hour reading 06:59.
	if absf(total_hours - roundf(total_hours)) < 0.000001:
		total_hours = roundf(total_hours)
	_emit_changes(old_hours, int(floor(total_hours)))


## Cuts game time into slices of at most `max_step_seconds`. Time that does not fill a whole
## slice is kept for the next call, so every speed feeds the simulation the same slices.
func sim_steps(game_delta: float) -> Array[float]:
	var steps: Array[float] = []
	_carry += game_delta
	while _carry >= def.max_step_seconds:
		steps.append(def.max_step_seconds)
		_carry -= def.max_step_seconds
	return steps


## Picks a speed step. Returns false (and changes nothing) if it is not one of the allowed steps.
func set_speed(step: float) -> bool:
	if not def.speed_steps.has(step):
		return false
	if step != speed:
		speed = step
		speed_changed.emit(speed)
	return true


## The allowed step next to the current one: direction +1 = faster, -1 = slower.
## Stays on the current step at either end of the list.
func neighbour_step(direction: int) -> float:
	var index := def.speed_steps.find(speed)
	if index == -1:
		return speed
	return def.speed_steps[clampi(index + direction, 0, def.speed_steps.size() - 1)]


func set_paused(value: bool) -> void:
	if paused == value:
		return
	paused = value
	stop_forward()
	paused_changed.emit(paused)


## Plays one game hour while the game stays paused.
func forward_hour() -> void:
	_forward_slices = roundi(def.seconds_per_game_hour / def.max_step_seconds)


## True while that hour is still playing.
func is_forwarding() -> bool:
	return _forward_slices > 0


func stop_forward() -> void:
	_forward_slices = 0


func _forward_steps(real_delta: float) -> Array[float]:
	var steps: Array[float] = []
	var count := mini(_forward_slices, ceili(real_delta * def.forward_speed / def.max_step_seconds))
	for i in count:
		steps.append(def.max_step_seconds)
	_forward_slices -= count
	return steps


func _emit_changes(old_hours: int, new_hours: int) -> void:
	for absolute_hour in range(old_hours + 1, new_hours + 1):
		hour_changed.emit(absolute_hour % def.hours_per_day)
		if absolute_hour % def.hours_per_day == 0:
			day_changed.emit(int(absolute_hour / float(def.hours_per_day)) + 1)
			_emit_season_change(absolute_hour)


## How far into the next simulation slice the clock is (0 to 1): time handed out by `advance`
## that `sim_steps` has not used yet. Views blend positions with it so movement looks smooth
## even when a frame is shorter than a slice.
func slice_fraction() -> float:
	return clampf(_carry / def.max_step_seconds, 0.0, 1.0)


# --- seasons ---------------------------------------------------------------

## Works out the season from `total_hours` (see SeasonService).
var seasons: SeasonService


## The current season, or null with no seasons.
func season() -> SeasonDef:
	return seasons.season_at(total_hours)


## Day within the current season, from 1.
func day_in_season() -> int:
	return seasons.day_in_season_at(total_hours)


## The year, from 1.
func year() -> int:
	return seasons.year_at(total_hours)


## The current season's growth multiplier (1.0 with no seasons).
func growth_multiplier() -> float:
	return seasons.growth_multiplier_at(total_hours)


## "Spring, Day 2, 06:00" (day within the season); describe() with no seasons.
func describe_with_season() -> String:
	var current := season()
	if current == null:
		return describe()
	return "%s, Day %d, %02d:%02d" % [current.display_name, day_in_season(), hour(), minute()]


## Sends season_changed if the day that starts at `absolute_hour` is the first day of a season.
func _emit_season_change(absolute_hour: int) -> void:
	if not seasons.has_seasons():
		return
	var start_hours := float(absolute_hour)
	if seasons.day_in_season_at(start_hours) == 1:
		season_changed.emit(seasons.season_at(start_hours))
