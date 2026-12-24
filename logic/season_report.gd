class_name SeasonReport
extends RefCounted
## One season summed up, worked out from the SeasonLog and the chronicle when asked for.
## No nodes.

var season_name: String = ""
var year: int = 1
var first_day: int = 1
var last_day: int = 1
## False for the season still running.
var finished: bool = true
## The day counting started, if that was after the season began (0 = the whole season).
var counted_from: int = 0
var made: Dictionary = {}
var used: Dictionary = {}
var rotted: Dictionary = {}
var born: int = 0
var arrived: int = 0
var died: int = 0


## The last season that has ended, or null if the log saw none of it (or there are no seasons).
static func last_finished(state: GameState) -> SeasonReport:
	var clock := state.clock
	if not clock.seasons.has_seasons():
		return null
	var last := clock.day() - clock.day_in_season()
	if last < 1 or state.season_log.first_day == 0 or last < state.season_log.first_day:
		return null
	var seasons := clock.seasons.catalog.seasons
	var index := posmod(clock.seasons.season_index_at(clock.total_hours) - 1, seasons.size())
	var season := seasons[index]
	var report := _between(state, season, last - season.length_days + 1, last)
	return report


## The season running now, so far.
static func current(state: GameState) -> SeasonReport:
	var clock := state.clock
	if not clock.seasons.has_seasons():
		return null
	var report := _between(state, clock.season(), clock.day() - clock.day_in_season() + 1, clock.day())
	report.finished = false
	return report


static func _between(state: GameState, season: SeasonDef, from: int, to: int) -> SeasonReport:
	var report := SeasonReport.new()
	report.season_name = season.display_name
	# The middle of the last day, so the year is that day's year.
	report.year = state.clock.seasons.year_at((to - 0.5) * state.clock.def.hours_per_day)
	report.first_day = maxi(from, 1)
	report.last_day = to
	if state.season_log.first_day > report.first_day or from < 1:
		report.counted_from = maxi(state.season_log.first_day, 1)
	report.made = state.season_log.total(DailyLedger.MADE, from, to)
	report.used = state.season_log.total(DailyLedger.USED, from, to)
	report.rotted = state.season_log.total(DailyLedger.ROTTED, from, to)
	for entry in state.chronicle.entries:
		if entry.day < from or entry.day > to:
			continue
		match entry.kind:
			&"birth":
				report.born += 1
			&"newcomer":
				report.arrived += 1
			&"death":
				report.died += 1
	return report
