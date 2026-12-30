class_name PopulationSystem
extends RefCounted
## Once per game day: everyone gets older (children grow up and move into an adult bed), a
## stranger may come to the door of a house (one with a free adult bed first), and a couple may have a child if their
## house has a free child bed. Both need enough food. Numbers: PopulationDef. No nodes.

signal newcomer_arrived(worker: Worker)
## Someone waits to be let in (see GameState.stranger).
signal stranger_arrived(person: Worker)
signal child_born(child: Worker, mother: Worker, father: Worker)
## A child has had the birthday that makes them an adult.
signal came_of_age(worker: Worker)

var def: PopulationDef
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _system: WorkerSystem
var _state: GameState
var _unit: UnitDef
## Returns the meals in the stockpile (a Callable so logic needs no HUD).
var _meals: Callable


func _init(population_def: PopulationDef, state: GameState, system: WorkerSystem, unit: UnitDef, meals: Callable) -> void:
	def = population_def
	_state = state
	_system = system
	_unit = unit
	_meals = meals
	rng.randomize()
	state.stranger_welcomed.connect(_on_stranger_welcomed)
	state.building_removed.connect(_on_building_removed)
	state.stranger_left.connect(_on_stranger_left)
	state.welcome_rule_changed.connect(welcome_if_promising)
	state.construction_finished.connect(func(_building: PlacedBuilding, _site: ConstructionSite) -> void:
		welcome_if_promising())


## Call when a new game day starts.
func on_new_day() -> void:
	_age_everyone()
	_state.road_word.on_new_day()
	if _state.stranger == null:
		_maybe_stranger()
	else:
		_wait_another_day()
	_maybe_births()


func _age_everyone() -> void:
	for worker in _system.workers:
		worker.year_days += 1
		worker.days_until_known = maxi(worker.days_until_known - 1, 0)
		if worker.year_days < def.days_per_year:
			continue
		worker.year_days = 0
		var was_child := worker.is_child()
		worker.age += 1
		if was_child and not worker.is_child():
			worker.home = null   # leaves the child bed and looks for an adult bed
			worker.home_chosen = false
			came_of_age.emit(worker)
	_system.settle_homeless()


func _enough_food() -> bool:
	return _meals.is_valid() and float(_meals.call()) >= (_system.workers.size() + 1) * def.meals_per_settler


## Why the waiting stranger, who passes the welcome rule, still has to wait: "no free bed",
## "food is low" or "" (nothing is in the way, or the rule doesn't pick them).
func welcome_blocker() -> String:
	if _state.stranger == null or not _state.village_orders.is_promising(_state.stranger.person):
		return ""
	if not WelcomeStrangerCommand.new(_system).is_valid(_state):
		return "no free bed"
	return "" if _enough_food() else "food is low"


## Lets the waiting stranger in if the player's rule picks them and there is a bed and food.
## Applied directly, not through execute(): it isn't a player action, so it is never recorded.
## Nobody is ever turned away here.
func welcome_if_promising() -> void:
	if _state.stranger == null or not _state.village_orders.is_promising(_state.stranger.person):
		return
	if welcome_blocker() == "":
		WelcomeStrangerCommand.new(_system).apply(_state)


func _wait_another_day() -> void:
	welcome_if_promising()
	if _state.stranger == null:
		return
	_state.stranger.days_left -= 1
	if _state.stranger.days_left <= 0:
		_state.end_stranger(false)


func _maybe_stranger() -> void:
	if _state.region.fallen != 0:
		return   # nobody walks into a fallen village
	var chance := _state.road_word.arrival_chance(def.newcomer_chance_per_day)
	var roll := rng.randf()
	var events: WorldEventsDef = load("res://data/world_events.tres")
	var war := not _state.region.war.is_empty()
	if _state.nature.travellers_closed or roll >= chance * (events.refugee_factor if war else 1.0):
		return
	# Strangers come with or without a bed and food; with no bed they wait at any house.
	var house := _system.house_for_newcomer(null)
	for other in _state.buildings:
		if house == null and other.type.is_house() and not other.is_under_construction():
			house = other
	if house == null:
		return
	# Prefer a house with one lone adult and give it a partner of the other gender.
	var gender := -1
	for building in _state.buildings:
		var lone := _system.workers_of(building).filter(func(w: Worker) -> bool: return not w.is_child())
		if lone.size() == 1 and _system.has_free_bed(building, false) and _system.house_for_newcomer(building) == building:
			house = building
			gender = Worker.Gender.MALE if lone[0].is_female() else Worker.Gender.FEMALE
			break
	var person := _system.make_newcomer(_unit, house, gender)
	_follow_word(person)
	person.days_until_known = def.days_to_know
	_state.stranger = Stranger.new(person, def.stranger_wait_days)
	# The extra arrivals of a war are refugees.
	if roll >= chance:
		var from := _state.region.place(int(_state.region.war["sides"][0]))
		_state.messages.add(&"people", "%s has fled the fighting near %s" % [person.display_name, from.name])
	_state.stranger_changed.emit()
	stranger_arrived.emit(person)
	welcome_if_promising()


## A good or bad name on the road sometimes brings someone with a passion more or fewer.
func _follow_word(person: Worker) -> void:
	var shift := _state.road_word.passion_shift(rng)
	if shift > 0:
		var limit: int = _state.rules.passion_limit if _state.rules != null else 3
		WorkerProfiles.add_passion(person, limit, rng)
	elif shift < 0 and not person.skills.passions.is_empty():
		var had: Array = person.skills.passions.keys()
		person.skills.passions.erase(had[rng.randi_range(0, had.size() - 1)])
	if shift != 0:
		person.refresh_move_speed()


func _on_stranger_welcomed(worker: Worker) -> void:
	_state.road_word.welcomed()
	newcomer_arrived.emit(worker)


## Turning someone away, or keeping them waiting, only counts when there was a bed for them.
func _on_stranger_left(person: Worker, _turned_away: bool) -> void:
	if _system.house_for_newcomer(person.home) != null:
		_state.road_word.refused()


## The house the stranger waits at is gone: they move to another door, or leave.
func _on_building_removed(building: PlacedBuilding) -> void:
	if _state.stranger == null or _state.stranger.person.home != building:
		return
	var house := _system.house_for_newcomer(null)
	for other in _state.buildings:
		if house == null and other.type.is_house() and not other.is_under_construction():
			house = other
	if house == null:
		_state.end_stranger(false)
		return
	_state.stranger.person.home = house
	_state.stranger_changed.emit()


func _maybe_births() -> void:
	for house in _state.buildings:
		if not house.type.is_house() or house.is_under_construction():
			continue
		if not _system.has_free_bed(house, true) or not _enough_food():
			continue
		var parents := _parents_in(house)
		if parents.is_empty() or rng.randf() >= def.birth_chance_per_day:
			continue
		var mother := parents[0]
		var father := parents[1]
		var child := _system.spawn_worker(_unit, house)
		if child == null:
			continue
		child.mother_id = mother.settler_id
		child.father_id = father.settler_id
		child.surname = father.surname
		child.age = 0
		child.year_days = 0
		var limit: int = _state.rules.passion_limit if _state.rules != null else 3
		child.skills.passions = WorkerProfiles.inherit_passions(mother, father, limit, rng)
		child.refresh_move_speed()
		child_born.emit(child, mother, father)


## [mother, father] among the house's adults who aren't family (a married pair first), or [].
func _parents_in(house: PlacedBuilding) -> Array[Worker]:
	var adults := _system.workers_of(house).filter(func(w: Worker) -> bool: return not w.is_child())
	var result: Array[Worker] = []
	for woman: Worker in adults:
		for man: Worker in adults:
			if not woman.is_female() or man.is_female() or _system.family.are_related(woman, man):
				continue
			if woman.partner_id == man.settler_id:
				return [woman, man]
			if result.is_empty():
				result = [woman, man]
	return result
