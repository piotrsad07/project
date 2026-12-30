class_name IllnessSystem
extends RefCounted
## Once per game day: the ill get care (a healer and herbs), get better or worse, and may die;
## then others may fall ill (more likely when cold, hungry or homeless). Numbers: IllnessDef.
## The illness itself lives on the Worker (ill_days, untreated_days). No nodes.

signal fell_ill(worker: Worker, first_of_outbreak: bool)
signal recovered(worker: Worker)
## A healer's care pulled a gravely ill settler through: they owe them their life.
signal life_saved(saved: Worker, healer: Worker)
## The one who was saved sat up with their ill healer: the debt is paid.
signal debt_repaid(saved: Worker, healer: Worker)
## A settler died of an illness; `line` is the memorial sentence.
signal died(worker: Worker, line: String)

var def: IllnessDef
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem


func _init(illness_def: IllnessDef, state: GameState, system: WorkerSystem) -> void:
	def = illness_def
	_state = state
	_system = system
	rng.randomize()
	apply()


## Call when a new game day starts (after winter warmth has burnt the day's fuel).
func on_new_day() -> void:
	_progress_illnesses()
	_maybe_fall_ill()


## Gives every settler the speeds of their state of health (also used after a load).
func apply() -> void:
	for worker in _system.workers:
		_refresh(worker)


func ill_workers() -> Array[Worker]:
	return _system.workers.filter(func(worker: Worker) -> bool: return worker.is_ill())


## True if some settler works as healer.
func has_healer() -> bool:
	return healer_count() > 0


func healer_count() -> int:
	var count := 0
	for building in _healer_huts():
		if not building.work_paused:
			count += _state.assigned_workers(building).size()
	return count


## Remedy in the village's stock (the healer's huts make it, so theirs counts too).
func remedy_stock() -> int:
	return 0 if def.remedy == null else _state.stockpile.total(def.remedy)


## Chance that this healthy settler falls ill today.
func risk_for(worker: Worker) -> float:
	var risk := def.daily_chance
	if _state.nature.plague_days > 0:
		risk *= _plague().plague_illness_multiplier
	var life: LifeDef = _state.rules.life if _state.rules != null else null
	if life != null and _state.life.bathed_since(worker.settler_id, _state.clock.day() - life.bath_every_days):
		risk *= life.bath_ill_multiplier
	if worker.is_cold:
		risk *= def.cold_chance_multiplier
	if worker.hunger_status != "":
		risk *= def.hungry_chance_multiplier
	if worker.home == null:
		risk *= def.homeless_chance_multiplier
	return minf(risk, 1.0)


## Makes this settler ill from today.
func make_ill(worker: Worker) -> void:
	var first := ill_workers().is_empty()
	worker.ill_days = def.ill_days
	worker.untreated_days = 0
	_refresh(worker)
	fell_ill.emit(worker, first)


## Care goes to the worst cases first, as far as the healers and the herbs reach.
func _progress_illnesses() -> void:
	var patients := ill_workers()
	patients.sort_custom(func(a: Worker, b: Worker) -> bool: return a.untreated_days > b.untreated_days)
	var places := healer_count() * def.patients_per_healer
	for worker in patients:
		var cared := places > 0 and _use_remedy()
		if cared:
			if worker.is_gravely_ill():
				_owe_life(worker)
			places -= 1
			worker.untreated_days = 0
			worker.ill_days = maxi(worker.ill_days - def.days_healed_with_care, 0)
		else:
			worker.untreated_days += 1
			if _dies(worker):
				_bury(worker)
				continue
			worker.ill_days = maxi(worker.ill_days - 1, 0)
		_repay_debts(worker)
		if _state.grove.heals_extra_today():
			worker.ill_days = maxi(worker.ill_days - 1, 0)
		if worker.ill_days == 0:
			worker.untreated_days = 0
			recovered.emit(worker)
		_refresh(worker)


func _maybe_fall_ill() -> void:
	if _state.clock.day() < def.first_day:
		return
	var limit := maxi(1, int(_system.workers.size() * def.max_ill_share))
	var ill := ill_workers().size()
	for worker in _system.workers:
		if ill >= limit:
			return
		if not worker.is_ill() and rng.randf() < risk_for(worker):
			make_ill(worker)
			ill += 1


func _owe_life(patient: Worker) -> void:
	if _state.life.debts.has(patient.settler_id):
		return
	for building in _healer_huts():
		for healer in _state.assigned_workers(building):
			if healer != patient and not building.work_paused:
				_state.life.debts[patient.settler_id] = healer.settler_id
				life_saved.emit(patient, healer)
				return


## Those who owe this ill healer their life sit up with them, once.
func _repay_debts(patient: Worker) -> void:
	var life: LifeDef = _state.rules.life if _state.rules != null else null
	if life == null:
		return
	for saved in _system.workers:
		if _state.life.debts.get(saved.settler_id, 0) == patient.settler_id and not saved.is_ill():
			_state.life.debts.erase(saved.settler_id)
			patient.ill_days = maxi(patient.ill_days - life.debt_ill_days, 0)
			debt_repaid.emit(saved, patient)
			return


static func _plague() -> NatureDef:
	return load("res://data/nature.tres")


## Only a gravely ill adult can die, and never in a village down to its last few adults.
func _dies(worker: Worker) -> bool:
	if not worker.is_gravely_ill() or worker.is_child():
		return false
	var adults := _system.workers.filter(func(other: Worker) -> bool: return not other.is_child()).size()
	var chance := def.grave_death_chance
	if _state.nature.plague_days > 0:
		chance *= _plague().plague_death_multiplier
	return adults > def.min_adults and rng.randf() < chance


func _bury(worker: Worker) -> void:
	var line := def.death_text.format({"name": worker.display_name, "age": worker.age, "day": _state.clock.day()})
	_state.life.memorials.append(line)
	_state.life.drop_wishes_of(worker.settler_id)
	_system.remove_worker(worker)
	died.emit(worker, line)


func _refresh(worker: Worker) -> void:
	worker.grave_after_days = def.grave_after_days
	var work := 1.0
	var walk := 1.0
	if worker.is_gravely_ill():
		work = def.grave_work_multiplier
		walk = def.grave_walk_multiplier
	elif worker.is_ill():
		work = def.ill_work_multiplier
		walk = def.ill_walk_multiplier
	worker.set_sick_factors(work, walk)


## Takes one patient's remedy, from a healer's hut first, then the stores. All or nothing.
func _use_remedy() -> bool:
	if def.remedy == null or remedy_stock() < def.remedy_per_patient:
		return false
	var left := def.remedy_per_patient
	for building in _healer_huts():
		var taken: int = building.storage.remove_available(def.remedy, left)
		_state.ledger.record(DailyLedger.USED, def.remedy, taken)
		left -= taken
	if left > 0:
		var cost: Dictionary[ResourceDef, int] = {def.remedy: left}
		return _state.stockpile.spend(cost)
	return true


func _healer_huts() -> Array[PlacedBuilding]:
	return _state.buildings.filter(func(building: PlacedBuilding) -> bool:
		return def.healer_profession != null and building.type.required_profession == def.healer_profession \
				and not building.is_under_construction())
