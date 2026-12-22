class_name VillageEffects
extends RefCounted
## Temporary village-wide bonuses and penalties (a feast, a letter's outcome, a cold winter...).
## One list for every feature. GameState owns it (`state.effects`); add one with
## GameState.add_village_effect(id, stat, amount, duration_game_hours).
## `amount` is added to a multiplier: 0.15 = 15% more, -0.1 = 10% less. Effects on the same
## stat add up. Adding an id that is already active replaces it.
## Workers use only the stats in SUPPORTED_STATS (see Worker.village_factor).

## Sent when an effect is added, removed or runs out.
signal changed

const SUPPORTED_STATS: Array[StringName] = [Stats.WORK_SPEED, Stats.MOVE_SPEED, Stats.HUNGER_DRAIN]


class Effect extends RefCounted:
	var id: StringName
	var stat: StringName
	var amount: float
	## The game hour (GameClock.total_hours) at which it ends.
	var until_hours: float


var _effects: Dictionary[StringName, Effect] = {}


## Returns false (and adds nothing) for an empty id or a stat workers don't use.
func add(id: StringName, stat: StringName, amount: float, until_hours: float) -> bool:
	if id == &"" or not SUPPORTED_STATS.has(stat):
		return false
	var effect := Effect.new()
	effect.id = id
	effect.stat = stat
	effect.amount = amount
	effect.until_hours = until_hours
	_effects[id] = effect
	changed.emit()
	return true


func remove(id: StringName) -> void:
	if _effects.erase(id):
		changed.emit()


func has(id: StringName) -> bool:
	return _effects.has(id)


## The game hour the effect ends, or -1.0 if it is not active.
func until_hours(id: StringName) -> float:
	return _effects[id].until_hours if _effects.has(id) else -1.0


## The sum of all active amounts for a stat (0.0 = nothing).
func bonus(stat: StringName) -> float:
	var total := 0.0
	for effect: Effect in _effects.values():
		if effect.stat == stat:
			total += effect.amount
	return total


## Drops the effects whose time is over.
func expire(now_hours: float) -> void:
	var ended: Array[StringName] = []
	for id in _effects:
		if now_hours >= _effects[id].until_hours:
			ended.append(id)
	for id in ended:
		_effects.erase(id)
	if not ended.is_empty():
		changed.emit()


## JSON-safe list for the save file.
func export_list() -> Array:
	var result: Array = []
	for effect: Effect in _effects.values():
		result.append({
			"id": String(effect.id),
			"stat": String(effect.stat),
			"amount": effect.amount,
			"until_hours": effect.until_hours,
		})
	return result


func import_list(entries: Array) -> void:
	for entry in entries:
		var amount := float(entry.get("amount", 0.0))
		var until_hours := float(entry.get("until_hours", 0.0))
		if is_finite(amount) and is_finite(until_hours):
			add(StringName(entry.get("id", "")), StringName(entry.get("stat", "")), amount, until_hours)
