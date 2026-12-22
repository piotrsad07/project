class_name PopulationSystem
extends RefCounted
## Once per game day: everyone gets older (children grow up and move into an adult bed), a
## newcomer may arrive if a house has a free adult bed, and a couple may have a child if their
## house has a free child bed. Both need enough food. Numbers: PopulationDef. No nodes.

signal newcomer_arrived(worker: Worker)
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


## Call when a new game day starts.
func on_new_day() -> void:
	_age_everyone()
	_maybe_newcomer()
	_maybe_births()


func _age_everyone() -> void:
	for worker in _system.workers:
		worker.year_days += 1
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


func _maybe_newcomer() -> void:
	if rng.randf() >= def.newcomer_chance_per_day or not _enough_food():
		return
	var house := _system.house_with_free_bed(false)
	if house == null:
		return
	# Prefer a house with one lone adult and give it a partner of the other gender.
	var gender := -1
	for building in _state.buildings:
		var lone := _system.workers_of(building).filter(func(w: Worker) -> bool: return not w.is_child())
		if lone.size() == 1 and _system.has_free_bed(building, false):
			house = building
			gender = Worker.Gender.MALE if lone[0].is_female() else Worker.Gender.FEMALE
			break
	var worker := _system.spawn_worker(_unit, house, gender)
	if worker != null:
		newcomer_arrived.emit(worker)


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
			if not woman.is_female() or man.is_female() or SocialSystem.are_family(woman, man):
				continue
			if woman.partner_id == man.settler_id:
				return [woman, man]
			if result.is_empty():
				result = [woman, man]
	return result
