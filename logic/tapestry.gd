class_name Tapestry
extends RefCounted
## The village's history as cloth panels, read from the chronicle: the first of each kind of
## event in a year. No nodes, nothing saved of its own.


## Oldest first: {"year": int, "kind": StringName, "title": String, "text": String}.
static func panels(state: GameState, def: LegacyDef) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen: Dictionary[String, bool] = {}
	for entry in state.chronicle.entries:
		if not def.tapestry_titles.has(entry.kind):
			continue
		var year := state.clock.seasons.year_at((entry.day - 1) * state.clock.seasons.hours_per_day)
		var key := "%d:%s" % [year, entry.kind]
		if seen.has(key):
			continue
		seen[key] = true
		result.append({"year": year, "kind": entry.kind, "title": def.tapestry_titles[entry.kind], "text": entry.text})
	return result
