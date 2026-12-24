class_name LoadSummary
extends RefCounted
## Where the village stands, for the scroll shown after loading a save: plain lines only.

## How many of the newest chronicle lines it shows.
const LATELY := 5


static func village(state: GameState, summary: SettlementSummary) -> PackedStringArray:
	var season := state.clock.season()
	var lines := PackedStringArray()
	lines.append("Day %d%s, year %d" % [state.clock.day(),
			"" if season == null else ", " + season.display_name.to_lower(), state.clock.year()])
	if state.ranks.current() != null:
		lines.append("Rank: %s" % state.ranks.current().display_name)
	var people := "Settlers: %d (%d adults, %d children)" % [summary.settlers(), summary.adults(), summary.children()]
	if summary.homeless() > 0:
		people += ", %d without a home" % summary.homeless()
	lines.append(people)
	if summary.has_happiness():
		lines.append("Happiness: %d" % summary.average_happiness())
	var eaten := summary.meals_eaten_per_day()
	if eaten > 0.0:
		lines.append("Food: about %d days" % int(summary.food_meals() / eaten))
	lines.append("Idle: %d" % summary.idle())
	if summary.silver() > 0:
		lines.append("Silver: %d" % summary.silver())
	if state.research.active != null:
		lines.append("Studying: %s" % state.research.active.display_name)
	return lines


## The newest chronicle lines, oldest first.
static func lately(chronicle: Chronicle) -> PackedStringArray:
	var lines := PackedStringArray()
	for entry in chronicle.entries.slice(maxi(chronicle.entries.size() - LATELY, 0)):
		lines.append("Day %d: %s" % [entry.day, entry.text])
	return lines
