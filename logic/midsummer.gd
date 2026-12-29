class_name Midsummer
extends RefCounted
## Midsummer contests, once a year on the middle day of summer, in the evening. The village
## gathers to watch unless another gathering (a wedding) is already on. No nodes.

var _state: GameState
var _system: WorkerSystem
var _rng: RandomNumberGenerator


func _init(state: GameState, system: WorkerSystem, rng: RandomNumberGenerator) -> void:
	_state = state
	_system = system
	_rng = rng


func tick(def: LegacyDef) -> void:
	var clock := _state.clock
	if _state.legacy.contest_year == clock.year() or not _is_midsummer(def):
		return
	var routine := _system.routine
	if routine != null and routine.phase() != DailyRoutine.Phase.EVENING:
		return
	_state.legacy.contest_year = clock.year()
	var winners := _hold(def)
	if routine != null and routine.gathering == null and not winners.is_empty():
		var place := _place()
		if place != null:
			routine.call_gathering(EveningGathering.new(place, "At the midsummer contests", "Going to the contests"))


func _is_midsummer(def: LegacyDef) -> bool:
	var season := _state.clock.season()
	return season != null and season.id == def.contest_season \
			and _state.clock.day_in_season() == int((season.length_days + 1) / 2.0)


## Runs every contest and returns the winners.
func _hold(def: LegacyDef) -> Array[Worker]:
	var winners: Array[Worker] = []
	var grown := _system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child())
	if grown.size() < 2:
		return winners
	for worker in _system.workers:
		_system.happiness.add_moment(worker, "Midsummer contests", def.contest_points, def.contest_hours)
	for contest in def.contests:
		var winner := _winner(grown, contest, def.contest_luck)
		if winner == null:
			continue
		winners.append(winner)
		_system.happiness.add_moment(winner, "Won the %s" % contest.title, def.winner_points, def.contest_hours)
		var text := def.contest_text.format({"name": winner.display_name, "title": contest.title})
		_state.chronicle.add(&"contest", text, [winner])
		_state.messages.add(&"village", text, winner)
	_system.happiness.refresh()
	return winners


func _winner(grown: Array, contest: ContestDef, luck: int) -> Worker:
	var best: Worker = null
	var best_score := -1
	for worker: Worker in grown:
		var skill := worker.type.skills.find(contest.skill_id) if worker.type.skills != null else null
		if skill == null:
			continue
		var score := worker.skills.level(skill) + _rng.randi_range(0, luck)
		if score > best_score:
			best = worker
			best_score = score
	return best


## The Great Hall, else the tavern, else somebody's house.
func _place() -> PlacedBuilding:
	var fallback: PlacedBuilding = null
	for building in _state.buildings:
		if building.is_under_construction():
			continue
		if building.type.is_great_hall:
			return building
		if building.type.seats > 0 or (fallback == null and building.type.is_house()):
			fallback = building
	return fallback
