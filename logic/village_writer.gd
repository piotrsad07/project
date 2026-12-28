class_name VillageWriter
extends RefCounted
## The village writer: at the end of each season the most learned grown settler writes a few
## lines about it into the chronicle. They keep the post while they live here. No nodes.

var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system


## The writer, choosing one if there is none; null if no grown settler lives here.
func writer(def: LegacyDef) -> Worker:
	var chosen := _system.worker_by_id(_state.legacy.writer_id) if _state.legacy.writer_id != 0 else null
	if chosen != null:
		return chosen
	var best := -1
	for worker in _system.workers:
		var skill := worker.type.skills.find(def.writer_skill) if worker.type.skills != null else null
		if worker.is_child() or skill == null:
			continue
		if worker.skills.level(skill) > best:
			best = worker.skills.level(skill)
			chosen = worker
	_state.legacy.writer_id = 0 if chosen == null else chosen.settler_id
	return chosen


## Call on the first day of a season.
func write_last_season() -> void:
	var def := _state.rules.legacy if _state.rules != null else null
	var seasons := _state.clock.seasons
	if def == null or not seasons.has_seasons():
		return
	var author := writer(def)
	if author == null:
		return
	var list := seasons.catalog.seasons
	var last := list[posmod(seasons.season_index_at(_state.clock.total_hours) - 1, list.size())]
	var text := def.writer_text.format({"name": author.display_name, "season": last.display_name.to_lower(),
			"news": _news(def, _state.clock.day() - last.length_days)})
	_state.chronicle.add(&"writer", text, [author])
	_state.messages.add(&"village", "%s has written about the season (Chronicle, C)" % author.display_name, author)


func _news(def: LegacyDef, from_day: int) -> String:
	var counts: Dictionary[StringName, int] = {}
	for entry in _state.chronicle.entries:
		if entry.day >= from_day and entry.day < _state.clock.day():
			counts[entry.kind] = counts.get(entry.kind, 0) + 1
	var lines: PackedStringArray = []
	for kind in def.writer_lines:
		if counts.has(kind):
			lines.append(def.writer_lines[kind].format({"count": counts[kind]}))
	if lines.is_empty():
		lines.append(def.writer_quiet)
	lines.append(def.writer_count_text.format({"count": _system.workers.size()}))
	return " ".join(lines)
