class_name MasterSystem
extends RefCounted
## A wandering master may ask to stay for a season: one adult bed and food from the stores, and
## everyone learns one skill faster meanwhile. Not a settler. Numbers: MasterDef. No nodes.

signal changed

enum Phase { NONE, ASKING, STAYING }

var def: MasterDef = load("res://data/master.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var phase: Phase = Phase.NONE
## The skill on offer, or being taught.
var skill: SkillDef
var days_left: int = 0
## Where the master sleeps (null unless staying).
var house: PlacedBuilding
## The year a master last asked (0 = never).
var last_year: int = 0
var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.clock.season_changed.connect(func(_season: SeasonDef) -> void: _maybe_ask())
	state.building_removed.connect(_on_building_removed)
	system.worker_spawned.connect(_teach)


func on_new_day() -> void:
	if phase == Phase.ASKING:
		days_left -= 1
		if days_left <= 0:
			decline()
	elif phase == Phase.STAYING:
		if not _feed():
			_leave(def.hungry_text)
			return
		days_left -= 1
		if days_left <= 0:
			_leave(def.left_text)


func _maybe_ask() -> void:
	var year := _state.clock.year()
	if phase != Phase.NONE or year < def.first_year or year == last_year:
		return
	if rng.randf() >= def.chance_per_season or _system.house_for_newcomer(null) == null:
		return
	var trained: Array[SkillDef] = []
	for worker in _system.workers:
		var current := worker.current_skill()
		if current != null and not trained.has(current):
			trained.append(current)
	if not trained.is_empty():
		ask(trained[rng.randi_range(0, trained.size() - 1)])


func ask(wanted: SkillDef) -> void:
	phase = Phase.ASKING
	skill = wanted
	days_left = def.ask_days
	last_year = _state.clock.year()
	_state.messages.add(&"people", "A wandering master asks to stay and teach %s" % skill.display_name)
	changed.emit()


func can_accept() -> bool:
	return phase == Phase.ASKING and _system.house_for_newcomer(null) != null


func accept() -> void:
	if not can_accept():
		return
	move_in(_system.house_for_newcomer(null), def.stay_days)
	var text := def.came_text.format({"skill": skill.display_name})
	_state.chronicle.add(&"master", text)
	_state.messages.add(&"people", text, null, house)


func decline() -> void:
	if phase == Phase.ASKING:
		_clear()


## Takes a bed and starts teaching (also when a save is loaded).
func move_in(where: PlacedBuilding, days: int) -> void:
	phase = Phase.STAYING
	house = where
	house.guests += 1
	days_left = days
	for worker in _system.workers:
		_teach(worker)
	changed.emit()


func _teach(worker: Worker) -> void:
	var on := phase == Phase.STAYING
	worker.lesson_skill = skill.id if on else &""
	worker.lesson_multiplier = def.xp_multiplier if on else 1.0


func _clear() -> void:
	phase = Phase.NONE
	if house != null:
		house.guests -= 1
		house = null
	for worker in _system.workers:
		_teach(worker)
	skill = null
	days_left = 0
	changed.emit()


func _leave(line: String) -> void:
	_clear()
	_state.chronicle.add(&"master", line)
	_state.messages.add(&"people", line)


## Takes the day's food from the stores. False if there is not enough.
func _feed() -> bool:
	var cost: Dictionary[ResourceDef, int] = {}
	var missing := def.food_value_per_day
	for resource in _state.food_order.ordered(_foods()):
		var units := mini(ceili(missing / resource.food_value), _state.stockpile.total(resource))
		if units > 0:
			cost[resource] = units
			missing -= units * resource.food_value
		if missing <= 0.0:
			break
	if missing > 0.0 or not _state.stockpile.spend(cost):
		return false
	for resource in cost:
		_state.ledger.record(DailyLedger.USED, resource, cost[resource])
	return true


func _foods() -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	var all: ResourceCatalog = load("res://data/resource_catalog.tres")
	for resource in all.resources:
		if resource.food_value > 0:
			result.append(resource)
	return result


## The master's house is gone: another free bed, or they leave.
func _on_building_removed(building: PlacedBuilding) -> void:
	if phase != Phase.STAYING or building != house:
		return
	house.guests -= 1
	house = null
	var other := _system.house_for_newcomer(null)
	if other == null:
		_leave(def.left_text)
		return
	house = other
	house.guests += 1
	changed.emit()
