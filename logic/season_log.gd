class_name SeasonLog
extends RefCounted
## What the season report and the year chart are made of: goods made, used and rotted on each
## game day, and a few samples a day of food, wood and people. Saved as "history". No nodes.

## Older days and samples are dropped (two years of 12 days).
const KEEP_DAYS := 24

var _state_ref: WeakRef
## The first day this log saw (0 = nothing yet). Seasons before it are only partly known.
var first_day: int = 0
## day -> {DailyLedger kind -> {resource id -> amount}}
var _days: Dictionary = {}
## Oldest first: [slot, meals, wood, people]. A slot is a fixed part of a day.
var samples: Array[Array] = []


func _init(state: GameState) -> void:
	_state_ref = weakref(state)


## Adds to today's count; a negative amount takes back (never below nothing).
func record(kind: String, resource_id: StringName, amount: int) -> void:
	var day := _today()
	if not _days.has(day):
		_days[day] = {}
		_drop_old_days(day)
	var counts: Dictionary = _days[day].get_or_add(kind, {})
	counts[resource_id] = maxi(counts.get(resource_id, 0) + amount, 0)


## {resource id -> amount} of one kind, summed over the days `from` to `to`.
func total(kind: String, from: int, to: int) -> Dictionary:
	var result: Dictionary = {}
	for day: int in _days:
		if day < from or day > to:
			continue
		var counts: Dictionary = _days[day].get(kind, {})
		for id: StringName in counts:
			result[id] = result.get(id, 0) + counts[id]
	return result


## True once the clock has reached a slot with no sample yet (cheap: ask every step).
func wants_sample(per_day: int) -> bool:
	return samples.is_empty() or samples.back()[0] < _slot(per_day)


## Takes this slot's sample, if it has none.
func sample(per_day: int, keep_days: int, meals: int, wood: int, people: int) -> void:
	if not wants_sample(per_day):
		return
	_today()
	samples.append([_slot(per_day), meals, wood, people])
	while samples.size() > per_day * keep_days:
		samples.pop_front()


func to_dictionary() -> Dictionary:
	var days: Dictionary = {}
	for day: int in _days:
		var kinds: Dictionary = {}
		for kind: String in _days[day]:
			var counts: Dictionary = {}
			for id: StringName in _days[day][kind]:
				counts[String(id)] = _days[day][kind][id]
			kinds[kind] = counts
		days[str(day)] = kinds
	return {"first_day": first_day, "days": days, "samples": samples.duplicate(true)}


## Older saves have nothing: the log starts again from the day they are loaded.
func read(data: Variant) -> void:
	var saved: Dictionary = data if data is Dictionary else {}
	first_day = int(saved.get("first_day", 0))
	_days.clear()
	var days: Dictionary = saved.get("days", {})
	for day: String in days:
		var kinds: Dictionary = {}
		for kind: String in days[day]:
			var counts: Dictionary = {}
			for id: String in days[day][kind]:
				counts[StringName(id)] = int(days[day][kind][id])
			kinds[kind] = counts
		_days[int(day)] = kinds
	samples.clear()
	for row: Array in saved.get("samples", []):
		samples.append([int(row[0]), int(row[1]), int(row[2]), int(row[3])])
	_today()


func _slot(per_day: int) -> int:
	var clock := (_state_ref.get_ref() as GameState).clock
	return int(clock.total_hours * per_day / clock.def.hours_per_day)


func _today() -> int:
	var day := (_state_ref.get_ref() as GameState).clock.day()
	if first_day == 0:
		first_day = day
	return day


func _drop_old_days(today: int) -> void:
	for day: int in _days.keys():
		if day <= today - KEEP_DAYS:
			_days.erase(day)
