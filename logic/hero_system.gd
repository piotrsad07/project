class_name HeroSystem
extends RefCounted
## Heroes: who turns up at a door, what the advisors give the village and when they walk to the
## Great Banner Hall. Numbers: HeroesDef. No nodes.

signal arrived(person: Worker)

var def: HeroesDef = load(HeroesDef.PATH)
var rng := RandomNumberGenerator.new()
## Hero kind -> the day one of that kind was last lost.
var lost_day: Dictionary[StringName, int] = {}
var _state: GameState
var _system: WorkerSystem
var _unit: UnitDef


func _init(state: GameState, system: WorkerSystem, unit: UnitDef) -> void:
	_state = state
	_system = system
	_unit = unit
	rng.randomize()
	system.worker_removed.connect(func(worker: Worker) -> void:
		if worker.hero != &"":
			lost_day[worker.hero] = _state.clock.day())


func on_new_day() -> void:
	if _state.stranger != null or _state.region.fallen != 0 or _state.nature.travellers_closed \
			or rng.randf() >= def.arrival_chance_per_day:
		return
	var open := def.heroes.filter(can_come)
	if not open.is_empty():
		offer(open[rng.randi() % open.size()])


func can_come(hero: HeroDef) -> bool:
	var living := _system.workers.filter(func(w: Worker) -> bool: return w.hero == hero.id).size()
	var places := barracks().size() if hero.stationed else 1
	if living >= places:
		return false
	if lost_day.has(hero.id) and _state.clock.day() - lost_day[hero.id] < def.return_days:
		return false
	return hall() != null if hero.is_advisor else _state.ranks.has_reached(def.leader_rank)


## Finished barracks.
func barracks() -> Array[PlacedBuilding]:
	return _state.buildings.filter(func(building: PlacedBuilding) -> bool:
		return building.type.is_barracks and not building.is_under_construction())


## Puts a hero of this kind at a house door. Needs a free adult bed.
func offer(hero: HeroDef) -> bool:
	var house := _system.house_for_newcomer(null)
	if house == null or _unit == null:
		return false
	var person := _system.make_newcomer(_unit, house)
	person.hero = hero.id
	person.age = rng.randi_range(hero.min_age, hero.max_age)
	person.days_until_known = 0
	for skill: SkillDef in (_unit.skills.skills if _unit.skills != null else []):
		if hero.skill_levels.has(skill.id):
			person.skills.xp[skill.id] = mini(hero.skill_levels[skill.id], person.skills.cap(skill)) * skill.xp_per_level
	person.weapon = hero.weapon
	_state.stranger = Stranger.new(person, def.wait_days)
	_state.messages.add(&"people", "%s, a %s, waits at a door" % [person.display_name, hero.title.to_lower()])
	_state.stranger_changed.emit()
	arrived.emit(person)
	return true


## The finished Great Banner Hall, or null.
func hall() -> PlacedBuilding:
	for building in _state.buildings:
		if building.type.is_great_hall and not building.is_under_construction():
			return building
	return null


## Turns each advisor's bonus on while they live here and the Hall stands, off otherwise.
func refresh_bonuses() -> void:
	var standing := hall() != null
	for hero in def.heroes:
		if not hero.is_advisor:
			continue
		var id := StringName("hero_%s" % hero.id)
		var wanted := standing and _system.workers.any(func(w: Worker) -> bool: return w.hero == hero.id)
		if wanted and not _state.effects.has(id):
			_state.add_village_effect(id, hero.stat, hero.amount, 1.0e12)
		elif not wanted and _state.effects.has(id):
			_state.effects.remove(id)


## An idle hero walks to their place in work hours: advisors to the Hall, leaders to a barracks.
func send(worker: Worker, service: PathfindingService) -> void:
	var kind := HeroesDef.find(worker.hero)
	if kind == null or worker.state != Worker.State.IDLE:
		return
	var places := barracks()
	var place: PlacedBuilding = hall() if kind.is_advisor \
			else (places[worker.settler_id % places.size()] if not places.is_empty() else null)
	if place != null:
		worker.begin(AdviseTask.new(place, service))
