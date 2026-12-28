class_name VillageLife
extends RefCounted
## The rules of village life: animals, food rot, pets, apprentices, wishes, old age,
## masterworks, the bard and beauty. WorkerSystem owns it and ticks it. Numbers: LifeDef
## (GameRulesDef.life); without one nothing happens.

## A line for the player, e.g. "Odette wishes for 8 bread", and who it is about (or null).
signal news(text: String, who: Worker)
## Sent when a settler dies of old age (the chronicle writes it down).
signal died(worker: Worker, line: String)
signal masterwork_made(worker: Worker, skill: SkillDef)

var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _hour: int = -1
var _second: float = 0.0


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.construction_finished.connect(_on_construction_finished)


func def() -> LifeDef:
	return _state.rules.life if _state.rules != null else null


func tick(delta: float) -> void:
	var life := def()
	if life == null:
		return
	var state_life := _state.life
	if state_life.last_day == 0:
		Wildlife.populate(_state, life.animals_at_start, rng)
		state_life.last_day = _state.clock.day()
	var hour := int(_state.clock.total_hours)
	if hour != _hour:
		_hour = hour
		Wildlife.wander(_state, rng, life.wilds)
	_second += delta
	if _second >= 1.0:
		_second = 0.0
		_apply_apprentices(life)
		_retire_elders()
		_apply_elder_help(life)
	while state_life.last_day < _state.clock.day():
		state_life.last_day += 1
		_on_new_day(life, state_life.last_day)


## True today if a charter rule says nobody works.
func is_rest_day() -> bool:
	return _active_rules().any(func(rule: CharterRuleDef) -> bool:
		return rule.rest_every_days > 0 and _state.clock.day() % rule.rest_every_days == 0)


## Extra work speed at night from the charter.
func night_bonus() -> float:
	var total := 0.0
	for rule in _active_rules():
		total += rule.night_work_bonus
	return total


## A rest day comes every so many days (0 = never): nobody gets hungry then.
func rest_every_days() -> int:
	var every := 0
	for rule in _active_rules():
		if rule.rest_every_days > 0:
			every = rule.rest_every_days if every == 0 else mini(every, rule.rest_every_days)
	return every


func hunger_multiplier() -> float:
	var total := 1.0
	for rule in _active_rules():
		total *= rule.hunger_multiplier
	return total


## The village's beauty: what its finished gardens and statues add up to.
func beauty() -> int:
	var total := 0
	for building in _state.buildings:
		if not building.is_under_construction():
			total += building.type.beauty
	return total


## The rules that burn something (the common pot) take their fuel for the day.
func _burn_fuel() -> void:
	for rule in _active_rules():
		if rule.fuel == null:
			continue
		var wanted := ceili(_system.workers.size() / float(rule.settlers_per_fuel))
		var units := mini(wanted, _state.stockpile.total(rule.fuel))
		if units > 0 and _state.stockpile.spend({rule.fuel: units} as Dictionary[ResourceDef, int]):
			_state.ledger.record(DailyLedger.USED, rule.fuel, units)


## Switched on, and fuelled if it needs fuel.
func _active_rules() -> Array[CharterRuleDef]:
	var result: Array[CharterRuleDef] = []
	if def() != null:
		result.assign(def().charter.filter(func(rule: CharterRuleDef) -> bool: return _state.life.charter.has(rule.id) \
				and (rule.fuel == null or _state.stockpile.total(rule.fuel) > 0)))
	return result


func _on_new_day(life: LifeDef, day: int) -> void:
	_burn_fuel()
	Spoilage.on_new_day(_state, life)
	Wildlife.breed(_state, life, rng)
	var watched := _system.routine != null and _system.routine.watch_posted()
	for line in Wilds.on_new_day(_state, life, rng, watched):
		news.emit(line, null)
	_maybe_pets(life)
	_maybe_wish(life, day)
	_maybe_deaths(life, day)
	_maybe_masterworks(life)


func _maybe_pets(life: LifeDef) -> void:
	var has_food := _system.food_finder.has_food()
	if has_food and _state.life.cats < life.pet_cap and rng.randf() < life.pet_chance:
		_state.life.cats += 1
		news.emit("A stray cat has moved in", null)
	var has_lodge := _state.buildings.any(func(b: PlacedBuilding) -> bool: return b.type.hunts and not b.is_under_construction())
	if has_lodge and _state.life.dogs < life.pet_cap and rng.randf() < life.pet_chance:
		_state.life.dogs += 1
		news.emit("A stray dog has joined the hunters", null)


## A young settler near someone much better at the same skill learns faster.
func _apply_apprentices(life: LifeDef) -> void:
	for worker in _system.workers:
		worker.xp_multiplier = 1.0
		var skill := worker.current_skill()
		if skill == null or worker.is_child() or worker.age >= life.apprentice_below_age:
			continue
		for other in _system.workers:
			if other != worker and Vector2(other.tile - worker.tile).length() <= life.teacher_reach \
					and other.skills.level(skill) >= worker.skills.level(skill) + life.teacher_level_gap:
				worker.xp_multiplier = life.apprentice_xp_multiplier
				break


## An elder leaves a heavy job (a haul or build job already taken is finished first).
func _retire_elders() -> void:
	for worker in _system.workers:
		var job := worker.profession()
		if worker.workplace == null or not worker.is_elder() or job == null or not job.heavy_work:
			continue
		_state.unassign_worker(worker)
		news.emit("%s is now an elder and leaves heavy work" % worker.display_name, worker)


## Grown-ups near an elder who is up and about work faster. Elders don't add up.
func _apply_elder_help(life: LifeDef) -> void:
	for worker in _system.workers:
		worker.elder_help_factor = 1.0
	for elder in _system.workers:
		if not elder.is_elder() or elder.task is HomeTask or elder.task is TavernTask \
				or elder.task is PastimeTask or elder.task is GatheringTask:
			continue
		for other in _system.workers:
			if other != elder and not other.is_child() \
					and Vector2(other.tile - elder.tile).length() <= life.elder_reach:
				other.elder_help_factor = life.elder_help_multiplier


func _maybe_wish(life: LifeDef, day: int) -> void:
	if day % life.wish_every_days != 0 or life.wish_goods.is_empty() or _system.workers.is_empty():
		return
	var worker := _system.workers[rng.randi() % _system.workers.size()]
	if _state.life.has_wish(worker.settler_id):
		return
	var goods: Array = life.wish_goods.keys().filter(_can_be_had)
	if goods.is_empty():
		return
	var resource: ResourceDef = goods[rng.randi() % goods.size()]
	_state.life.wishes.append({"id": worker.settler_id, "who": worker.display_name, "resource": String(resource.id), "amount": life.wish_goods[resource]})
	news.emit("%s wishes for %d %s" % [worker.display_name, life.wish_goods[resource], resource.display_name.to_lower()], worker)


## In stock, or some workplace makes it: nobody wishes for what the village has never had.
func _can_be_had(resource: ResourceDef) -> bool:
	return _state.stockpile.total(resource) > 0 or _state.buildings.any(func(building: PlacedBuilding) -> bool:
		return not building.type.is_warehouse and not building.type.is_pile and building.offers(resource))


func _maybe_deaths(life: LifeDef, day: int) -> void:
	if life.old_age <= 0:
		return
	for worker in _system.workers.duplicate():
		if worker.age < life.old_age or rng.randf() >= life.old_age_death_chance:
			continue
		var buried := _state.buildings.any(func(b: PlacedBuilding) -> bool: return b.type.is_graveyard and not b.is_under_construction())
		var line := "%s, %d, %s on day %d" % [worker.display_name, worker.age, "buried" if buried else "laid to rest", day]
		_state.life.memorials.append(line)
		_state.life.wishes = _state.life.wishes.filter(func(wish: Dictionary) -> bool: return wish["who"] != worker.display_name)
		_system.remove_worker(worker)
		news.emit(line, worker)
		died.emit(worker, line)


func _maybe_masterworks(life: LifeDef) -> void:
	for worker in _system.workers:
		var skill := worker.current_skill()
		if skill == null or worker.skills.level(skill) < life.masterwork_level or rng.randf() >= life.masterwork_chance:
			continue
		var line := "%s's masterwork of %s" % [worker.display_name, skill.display_name.to_lower()]
		_state.life.masterworks.append(line)
		news.emit(line, worker)
		masterwork_made.emit(worker, skill)


func _on_construction_finished(building: PlacedBuilding, _site: ConstructionSite) -> void:
	if building.type.is_great_hall and not _state.life.won:
		_state.life.won = true
		news.emit("The Great Banner Hall stands. Your village has triumphed!", null)
