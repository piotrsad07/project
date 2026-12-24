class_name DailyLedger
extends RefCounted
## Counts how much of each resource was made, used and lost to rot on each game day. Only
## today and yesterday are kept. A new day is noticed by itself, from the game clock.

## The kinds of count.
const MADE := "made"
const USED := "used"
const ROTTED := "rotted"

## Sent when a count changed.
signal changed

var _state: GameState
## The day `_today` belongs to (0 = nothing counted or read yet).
var _day: int = 0
## The first day this ledger saw: before the day after it there is no whole yesterday.
var _first_day: int = 0
## kind -> {resource id -> amount}
var _today: Dictionary = {}
var _yesterday: Dictionary = {}


func _init(state: GameState) -> void:
	_state = state


## Adds to today's count. `kind` is MADE, USED or ROTTED.
func record(kind: String, resource: ResourceDef, amount: int) -> void:
	if amount <= 0:
		return
	_sync()
	if not _today.has(kind):
		_today[kind] = {}
	_today[kind][resource.id] = _today[kind].get(resource.id, 0) + amount
	_state.season_log.record(kind, resource.id, amount)
	changed.emit()


## Takes a count back from today (an undone placement gives its goods back).
func take_back(kind: String, resource: ResourceDef, amount: int) -> void:
	_sync()
	var counted: int = _today.get(kind, {}).get(resource.id, 0)
	if amount <= 0 or counted <= 0:
		return
	_today[kind][resource.id] = maxi(counted - amount, 0)
	_state.season_log.record(kind, resource.id, -mini(amount, counted))
	changed.emit()


func record_all(kind: String, amounts: Dictionary[ResourceDef, int]) -> void:
	for resource in amounts:
		record(kind, resource, amounts[resource])


## True once a whole day has passed, so figures shown are yesterday's.
func has_yesterday() -> bool:
	_sync()
	return _day > _first_day


## The figure to show: yesterday's whole day, or today so far on the first day.
func shown(kind: String, resource: ResourceDef) -> int:
	var day: Dictionary = _yesterday if has_yesterday() else _today
	return day.get(kind, {}).get(resource.id, 0)


func to_dictionary() -> Dictionary:
	_sync()
	return {"day": _day, "first_day": _first_day, "today": _written(_today), "yesterday": _written(_yesterday)}


func read(data: Variant) -> void:
	var saved: Dictionary = data if data is Dictionary else {}
	_day = int(saved.get("day", 0))
	_first_day = int(saved.get("first_day", 0))
	_today = _parsed(saved.get("today", {}))
	_yesterday = _parsed(saved.get("yesterday", {}))
	changed.emit()


## Moves to the clock's day.
func _sync() -> void:
	var now := _state.clock.day()
	if _day == 0:
		_day = now
		_first_day = now
	elif now > _day:
		_yesterday = _today if now == _day + 1 else {}
		_today = {}
		_day = now


static func _written(day: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for kind: String in day:
		var amounts: Dictionary = {}
		for id: StringName in day[kind]:
			amounts[String(id)] = day[kind][id]
		result[kind] = amounts
	return result


static func _parsed(data: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for kind: String in data:
		var amounts: Dictionary = {}
		for id: String in data[kind]:
			amounts[StringName(id)] = int(data[kind][id])
		result[kind] = amounts
	return result
