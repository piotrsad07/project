class_name Renown
extends RefCounted
## What the village is known for: the goods it has made the most of. No nodes.

const MOOD_HOURS := 24.0

var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system


## The RenownDef the village is known for, or null.
func current(def: LegacyDef) -> RenownDef:
	for renown in def.renowns:
		if String(renown.id) == _state.legacy.known_for:
			return renown
	return null


## Adds yesterday's production, then names the village and cheers its people.
func on_new_day(def: LegacyDef) -> void:
	_count_yesterday(def)
	_choose(def)
	var known := current(def)
	if known == null:
		return
	for worker in _system.workers:
		_system.happiness.add_moment(worker, "Known for %s" % known.title, def.renown_points, MOOD_HOURS)


func _count_yesterday(def: LegacyDef) -> void:
	var yesterday := _state.clock.day() - 1
	var made := _state.season_log.total(DailyLedger.MADE, yesterday, yesterday)
	var counted: Dictionary[StringName, bool] = {}
	for renown in def.renowns:
		for id in renown.goods:
			counted[id] = true
	for id in counted:
		if made.get(id, 0) > 0:
			_state.legacy.made[String(id)] = _state.legacy.made.get(String(id), 0) + made[id]


## How far past (or short of) its mark a renown is; 1.0 or more earns it.
func _strength(renown: RenownDef) -> float:
	var total := 0
	for id in renown.goods:
		total += _state.legacy.made.get(String(id), 0)
	return total / float(renown.needed)


func _choose(def: LegacyDef) -> void:
	var held := current(def)
	var best := held
	var mark := 1.0 if held == null else _strength(held) * def.renown_switch
	for renown in def.renowns:
		if renown != held and _strength(renown) >= mark:
			best = renown
			mark = _strength(renown)
	if best == held:
		return
	_state.legacy.known_for = String(best.id)
	var text := def.renown_text.format({"title": best.title, "village": _state.identity.village_name})
	_state.chronicle.add(&"renown", text)
	_state.messages.add(&"village", text)
