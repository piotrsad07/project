class_name JourneySystem
extends RefCounted
## A young single settler may ask to leave and seek their fortune. With your blessing they are
## away for some years, not dead (ask FamilySystem.is_away), and come home with more skill,
## silver or a partner. Numbers: JourneyDef. No nodes.

## The question, or who is away, changed.
signal changed

var def: JourneyDef = load("res://data/journey.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## settler_id of who asks to leave (0 = nobody) and the days the question still waits.
var asker_id: int = 0
var ask_days_left: int = 0
## The settler who is away (null = nobody), the day they left and the day they come back.
var away: Worker
var left_day: int = 0
var return_day: int = 0
var _state: GameState
var _system: WorkerSystem
var _unit: UnitDef


func _init(state: GameState, system: WorkerSystem, unit: UnitDef) -> void:
	_state = state
	_system = system
	_unit = unit
	rng.randomize()
	system.worker_removed.connect(_on_worker_removed)


func on_new_day() -> void:
	if away != null:
		if _state.clock.day() >= return_day:
			_come_home()
		return
	if asker() != null:
		ask_days_left -= 1
		# Married or a parent since they asked: they stay.
		if ask_days_left <= 0 or not can_ask(asker()):
			_end_question()
		return
	if _system.workers.size() < def.min_settlers:
		return
	for worker in _system.workers:
		if can_ask(worker) and rng.randf() < def.chance_per_day:
			ask(worker)
			return


## Who asks to leave, or null.
func asker() -> Worker:
	return _system.worker_by_id(asker_id) if asker_id != 0 else null


## Young, single, childless and well.
func can_ask(worker: Worker) -> bool:
	return worker.age >= def.min_age and worker.age <= def.max_age and not worker.is_child() \
			and not worker.is_ill() and _system.family.partner(worker.settler_id) == 0 \
			and not _system.family.has_child(worker.settler_id)


func ask(worker: Worker) -> void:
	asker_id = worker.settler_id
	ask_days_left = def.ask_days
	_state.messages.add(&"people", "%s asks to leave and seek their fortune" % worker.display_name, worker)
	changed.emit()


## "Give your blessing": they leave the village.
func bless() -> void:
	var worker := asker()
	if worker == null or away != null:
		return
	_end_question()
	var text := def.left_text.format({"name": worker.display_name})
	_state.chronicle.add(&"journey", text, [worker])
	_state.messages.add(&"people", text)
	_state.life.drop_wishes_of(worker.settler_id)
	_system.remove_worker(worker)
	_system.family.mark_away(worker.settler_id)
	worker.home = null
	worker.mount = null
	worker.carried_resource = null
	worker.carried_amount = 0
	away = worker
	left_day = _state.clock.day()
	return_day = left_day + rng.randi_range(def.min_years, def.max_years) * def.days_per_year
	changed.emit()


## "Ask them to stay".
func ask_to_stay() -> void:
	var worker := asker()
	if worker == null:
		return
	_end_question()
	_system.happiness.add_moment(worker, def.stay_reason, def.stay_penalty)
	_system.happiness.refresh()


func _end_question() -> void:
	asker_id = 0
	ask_days_left = 0
	changed.emit()


func _on_worker_removed(worker: Worker) -> void:
	if worker.settler_id == asker_id:
		_end_question()


## Somewhere to step back into the village: a house door, else beside a settler.
func _arrival_cell(house: PlacedBuilding) -> Vector2i:
	if house != null:
		return house.entrance_cell()
	for building in _state.buildings:
		if building.type.is_house() and not building.is_under_construction():
			return building.entrance_cell()
	if not _system.workers.is_empty():
		return _system.workers[0].tile
	return _state.map.rect().get_center()


## A house with two free adult beds and an open door, or null.
func _house_for_two() -> PlacedBuilding:
	for building in _state.buildings:
		if building.type.is_house() and not building.is_under_construction() \
				and building.type.adult_beds - building.guests >= 2 \
				and _system.workers_of(building).all(func(w: Worker) -> bool: return w.is_child()) \
				and _system.house_for_newcomer(building) == building:
			return building
	return null


func _come_home() -> void:
	var worker := away
	away = null
	var days := worker.year_days + _state.clock.day() - left_day
	@warning_ignore("integer_division")
	worker.age += days / def.days_per_year
	worker.year_days = days % def.days_per_year
	var reward := rng.randi_range(0, 2)
	var pair_house := _house_for_two() if reward == 2 else null
	var house := pair_house if pair_house != null else _system.house_for_newcomer(null)
	_system.rejoin(worker, house, _arrival_cell(house))
	_system.family.forget_departed(worker.settler_id)
	var words := {"name": worker.display_name, "silver": def.silver}
	var line := def.silver_text
	var skill := _skill_to_improve(worker) if reward == 0 else null
	if pair_house != null:
		var gender := Worker.Gender.MALE if worker.is_female() else Worker.Gender.FEMALE
		var partner := _system.make_newcomer(_unit, pair_house, gender)
		words["partner"] = partner.display_name
		line = def.partner_text
		_system.take_in(partner, pair_house)
		_system.family.update_couples()
	elif skill != null:
		var levels := mini(worker.skills.level(skill) + def.skill_levels, worker.skills.cap(skill))
		worker.skills.xp[skill.id] = maxf(worker.skills.xp_of(skill), levels * skill.xp_per_level)
		worker.refresh_move_speed()
		words["skill"] = skill.display_name
		line = def.skill_text
	else:
		_state.treasury.add(def.silver)
	words["name"] = worker.display_name
	var text := line.format(words)
	_state.chronicle.add(&"journey", text, [worker])
	_state.messages.add(&"people", text, worker)
	changed.emit()


## A job skill they have a passion for, else any job skill; null if they are at every cap.
func _skill_to_improve(worker: Worker) -> SkillDef:
	if worker.type.skills == null:
		return null
	var keen: Array[SkillDef] = []
	var other: Array[SkillDef] = []
	for skill in worker.type.skills.skills:
		if skill.category != SkillDef.Category.JOB or worker.skills.level(skill) >= worker.skills.cap(skill):
			continue
		if worker.skills.special_passion(skill) != null:
			keen.append(skill)
		else:
			other.append(skill)
	var pool := keen if not keen.is_empty() else other
	return pool[rng.randi_range(0, pool.size() - 1)] if not pool.is_empty() else null
