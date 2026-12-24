class_name CalendarLines
extends RefCounted
## The short sentences under the sundial: how long the season lasts and when the next market
## day and feast come. Only reads. No nodes.


## "8 days left of spring", "" with no seasons.
static func season_line(clock: GameClock) -> String:
	var season := clock.season()
	if season == null:
		return ""
	var left := season.length_days - clock.day_in_season()
	var season_name := season.display_name.to_lower()
	if left <= 0:
		return "Last day of %s" % season_name
	return "%d %s left of %s" % [left, "day" if left == 1 else "days", season_name]


## "Market in 2 days, feast in 14 days". The market shows only once the village can have one.
static func events_line(state: GameState, market: Market, feast: FeastService) -> String:
	var parts: PackedStringArray = []
	if market != null and market.locked_reason(state).is_empty():
		var days := market.next_market_day(state.clock) - state.clock.day()
		if days == 0:
			parts.append("market is here" if market.is_open(state) else "market today")
		else:
			parts.append("market %s" % _when(days))
	if feast != null:
		if feast.is_offered(state):
			parts.append("feast can be held now")
		else:
			var days := state.clock.seasons.days_until(feast.season_id(), state.clock.total_hours)
			if days > 0:
				parts.append("feast %s" % _when(days))
	var line := ", ".join(parts)
	return line.substr(0, 1).to_upper() + line.substr(1)


static func _when(days: int) -> String:
	return "tomorrow" if days == 1 else "in %d days" % days
