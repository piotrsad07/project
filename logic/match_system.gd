class_name MatchSystem
extends RefCounted
## Marrying in from a friendly neighbour: you send a gift, and some days later a partner for one
## of your unmarried settlers arrives. One match at a time. No nodes.

var def: RegionDef = load("res://data/region.tres")
var _state: GameState
var _system: WorkerSystem
var _unit: UnitDef


func _init(state: GameState, system: WorkerSystem, unit: UnitDef) -> void:
	_state = state
	_system = system
	_unit = unit


## Grown settlers without a living husband or wife.
func candidates() -> Array[Worker]:
	return _system.workers.filter(_is_free)


## Why this match can't be asked for ("" = it can).
func problem(place_id: int, settler_id: int) -> String:
	var place := _state.region.place(place_id)
	if not _state.region.match_pending.is_empty():
		return "A match is already on its way"
	if place == null or not place.alive() or place.opinion < def.match_opinion_needed:
		return "They must be friendly with you first"
	var worker := _system.worker_by_id(settler_id)
	if worker == null or not _is_free(worker):
		return "Pick one unmarried grown-up"
	if not _state.treasury.can_pay(def.match_gift):
		return "The gift costs %d silver" % def.match_gift
	return ""


## Without checking. Use execute(ArrangeMatchCommand).
func ask(place_id: int, settler_id: int) -> void:
	_state.treasury.pay(def.match_gift)
	_state.region.match_pending = {"place": place_id, "settler": settler_id,
			"day": _state.clock.day() + def.match_days}
	var line := "%s is looking for a match for %s" % [_state.region.place(place_id).name,
			_system.worker_by_id(settler_id).display_name]
	_state.messages.add(&"people", line, _system.worker_by_id(settler_id))
	_state.region.changed.emit()


func on_new_day() -> void:
	var pending := _state.region.match_pending
	if pending.is_empty() or _state.clock.day() < int(pending.get("day", 0)):
		return
	var settler_id := int(pending.get("settler", 0))
	var worker := _system.worker_by_id(settler_id)
	var place := _state.region.place(int(pending.get("place", 0)))
	if worker == null and _system.family.is_away(settler_id):
		return   # wait for them to come home
	if worker == null or not _is_free(worker) or place == null or not place.alive() \
			or place.opinion < def.match_opinion_needed:
		_state.region.match_pending = {}
		_state.treasury.add(def.match_gift)
		_state.messages.add(&"people", "The match is called off and the gift comes back")
		return
	var house := worker.home if worker.home != null and _system.has_free_bed(worker.home, false) \
			else _system.house_for_newcomer(null)
	if house == null:
		if not pending.get("told", false):
			pending["told"] = true
			_state.messages.add(&"people", "A partner from %s is waiting for a free bed" % place.name)
		return
	var gender := Worker.Gender.MALE if worker.is_female() else Worker.Gender.FEMALE
	var partner := _system.make_newcomer(_unit, house, gender)
	_system.take_in(partner, house)
	_system.family.wed(worker, partner)
	_state.region.match_pending = {}
	RegionSystem.change_opinion(_state, place, def.match_opinion)
	var line := "%s came from %s and married %s" % [partner.display_name, place.name, worker.display_name]
	_state.chronicle.add(&"journey", line, [worker, partner])
	_state.messages.add(&"people", line, partner)


func _is_free(worker: Worker) -> bool:
	return not worker.is_child() and (worker.partner_id == 0 or _system.worker_by_id(worker.partner_id) == null
			and not _system.family.is_away(worker.partner_id))
