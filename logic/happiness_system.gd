class_name HappinessSystem
extends RefCounted
## Works out every settler's happiness from how they live right now, plus the good moments they
## still remember. WorkerSystem owns it and refreshes it. Numbers: HappinessDef
## (GameRulesDef.happiness); without one nothing happens and work speed stays as it is.
## Read a settler's score with `worker.happiness` and the reasons with `worker.happiness_reasons`.

## The village average changed.
signal changed

var _state: GameState
var _system: WorkerSystem
var _average: int = -1


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system


func def() -> HappinessDef:
	return _state.rules.happiness if _state.rules != null else null


## Recomputes every settler.
func refresh() -> void:
	var happiness := def()
	if happiness == null:
		return
	var beauty := mini(_system.life.beauty(), happiness.beauty_cap)
	var bard := _bard_is_playing()
	_system.hearts.prepare()
	for worker in _system.workers:
		_refresh_worker(worker, happiness, beauty, bard)
	var average := average_of(_system.workers)
	if average != _average:
		_average = average
		changed.emit()


## A good moment to remember for a while (a granted wish, a feast). The same text again
## only starts its time over. Without `hours` it lasts HappinessDef.moment_hours.
func add_moment(worker: Worker, text: String, points: int, hours: float = -1.0) -> void:
	var happiness := def()
	if happiness == null:
		return
	var until := _state.clock.total_hours + (hours if hours >= 0.0 else happiness.moment_hours)
	worker.moments = worker.moments.filter(func(moment: Dictionary) -> bool: return moment["text"] != text)
	worker.moments.append({"text": text, "points": points, "until_hours": until})


static func average_of(workers: Array[Worker]) -> int:
	if workers.is_empty():
		return 0
	var total := 0
	for worker in workers:
		total += worker.happiness
	return int(roundf(float(total) / workers.size()))


## Reasons across the village as {"text": String, "points": int, "count": int}, the worst first.
static func common_reasons(workers: Array[Worker]) -> Array[Dictionary]:
	var found: Dictionary = {}
	for worker in workers:
		for reason in worker.happiness_reasons:
			if not found.has(reason.text):
				found[reason.text] = {"text": reason.text, "points": reason.points, "count": 0}
			found[reason.text]["count"] += 1
	var result: Array[Dictionary] = []
	result.assign(found.values())
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["points"] * a["count"] < b["points"] * b["count"])
	return result


func unhappy_count() -> int:
	var happiness := def()
	if happiness == null:
		return 0
	return _system.workers.filter(func(worker: Worker) -> bool: return worker.happiness < happiness.unhappy_below).size()


func happy_count() -> int:
	var happiness := def()
	if happiness == null:
		return 0
	return _system.workers.filter(func(worker: Worker) -> bool: return worker.happiness >= happiness.happy_from).size()


func _refresh_worker(worker: Worker, happiness: HappinessDef, beauty: int, bard: bool) -> void:
	var reasons: Array[HappinessReason] = []
	_add_living(reasons, worker, happiness)
	_add_meals(reasons, worker, happiness)
	if worker.ambition_done:
		reasons.append(HappinessReason.new("A dream come true", happiness.ambition_points))
	if worker.has_warm_clothes():
		reasons.append(HappinessReason.new("Warm clothes", happiness.clothes_points))
	if _system.candles.has_light(worker.home):
		reasons.append(HappinessReason.new("Candlelight", happiness.candle_points))
	if worker.has_friend:
		reasons.append(HappinessReason.new("Has a friend", happiness.friend_points))
	if worker.has_rival_at_work:
		reasons.append(HappinessReason.new("Works beside someone they feud with", happiness.rival_points))
	if beauty > 0:
		reasons.append(HappinessReason.new("Gardens and statues", beauty))
	if bard:
		reasons.append(HappinessReason.new("The bard is playing", happiness.bard_points))
	var grove := _state.grove.happiness_reason()
	if grove != null:
		reasons.append(grove)
	if _state.speaker.happiness != 0:
		reasons.append(HappinessReason.new("The speaker's good cheer", _state.speaker.happiness))
	if HouseMemory.born_in(worker.home, worker.settler_id):
		reasons.append(HappinessReason.new("Living where they were born", _system.ties.def.birth_home_points))
	var numbers := _state.rules.visitors
	if numbers != null and worker.home != null and _state.visitors.painted.has(worker.home.grid_position):
		reasons.append(HappinessReason.new("A painted door", numbers.door_points))
	_system.hearts.add_reasons(reasons, worker)
	_system.raid_story.add_reasons(reasons)
	_add_moments(reasons, worker)
	var score := happiness.base_score
	for reason in reasons:
		score += reason.points
	score = clampi(score, 0, 100)
	var different := score != worker.happiness
	worker.happiness = score
	worker.happiness_reasons = reasons
	worker.happiness_work_multiplier = happiness.work_multiplier(score)
	if different:
		worker.state_changed.emit()


func _add_living(reasons: Array[HappinessReason], worker: Worker, happiness: HappinessDef) -> void:
	if worker.home != null:
		reasons.append(HappinessReason.new("Has a home", happiness.home_points))
	else:
		reasons.append(HappinessReason.new("Homeless", happiness.homeless_points))
	if worker.hunger_def != null and worker.hunger < worker.hunger_def.eat_below:
		reasons.append(HappinessReason.new("Hungry", happiness.hungry_points))
	if worker.is_cold:
		reasons.append(HappinessReason.new("Cold", happiness.cold_points))
	if worker.is_ill():
		reasons.append(HappinessReason.new("Ill", happiness.ill_points))
	if worker.workplace != null and worker.workplace.hours_length > 0:
		reasons.append(HappinessReason.new("Long hours", happiness.long_hours_points))
	elif worker.workplace != null and worker.workplace.hours_length < 0:
		reasons.append(HappinessReason.new("Short hours", happiness.short_hours_points))


func _add_meals(reasons: Array[HappinessReason], worker: Worker, happiness: HappinessDef) -> void:
	var kinds: Array[ResourceDef] = []
	for food in worker.recent_meals:
		if food.adds_variety and not kinds.has(food):
			kinds.append(food)
	if kinds.size() >= 3:
		reasons.append(HappinessReason.new("Varied meals", happiness.three_foods_points))
	elif kinds.size() == 2:
		reasons.append(HappinessReason.new("Two kinds of food", happiness.two_foods_points))
	elif worker.recent_meals.size() >= 2:
		reasons.append(HappinessReason.new("Same food every time", happiness.one_food_points))


func _add_moments(reasons: Array[HappinessReason], worker: Worker) -> void:
	var now := _state.clock.total_hours
	worker.moments = worker.moments.filter(func(moment: Dictionary) -> bool: return moment["until_hours"] > now)
	for moment in worker.moments:
		reasons.append(HappinessReason.new(moment["text"], moment["points"]))


func _bard_is_playing() -> bool:
	return _state.buildings.any(func(building: PlacedBuilding) -> bool:
		return building.type.has_bard and not building.work_paused and not _system.workers_inside(building).is_empty())
