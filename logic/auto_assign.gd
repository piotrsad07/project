class_name AutoAssign
extends RefCounted
## "Fill all workplaces": which free settler goes into which empty place. Only empty places in
## finished workplaces that aren't stopped are filled, and nobody leaves a job. Best means level
## in the job's skill, then passion, then work speed, then the shorter way. Every workplace gets
## one worker before any gets a second, in the order of ProfessionDef.staffing_order.
## WorkPrioritiesDef.kept_free grown settlers stay free, unless a workplace whose profession
## builds_for_village (builder's workshop) has or gets a worker.
## It only plans; apply() does it with AssignWorkerCommand.


## One empty place.
class Slot:
	var building: PlacedBuilding
	## How many workers the building has before this place is filled.
	var turn: int
	var order: int
	var index: int


## One settler in one place, with what makes them good at it.
class Pick:
	var worker: Worker
	var slot: Slot
	var level: int
	var passion: float
	var speed: float
	var distance: int


## The settlers the player has to decide for: each is better (level, then passion) than every
## other free settler at two or more kinds of job with an empty place. Worker -> professions,
## their best first.
static func questions(state: GameState, system: WorkerSystem) -> Dictionary[Worker, Array]:
	var result: Dictionary[Worker, Array] = {}
	var slots := _open_slots(state)
	var pool := _free_settlers(state, system)
	if plan(state, system).is_empty():
		return result   # nobody would be placed, so there is nothing to ask
	var seen: Array[ProfessionDef] = []
	for slot in slots:
		var profession := slot.building.type.required_profession
		if profession in seen:
			continue
		seen.append(profession)
		var star := _stand_out(pool, slot.building)
		if star == null:
			continue
		if not result.has(star):
			result[star] = []
		(result[star] as Array).append(profession)
	for worker: Worker in result.keys():
		if (result[worker] as Array).size() < 2:
			result.erase(worker)
		else:
			(result[worker] as Array).sort_custom(func(a: ProfessionDef, b: ProfessionDef) -> bool:
				return _skill_beats(worker, a, b))
	return result


## Who goes where, in the order to assign them. `choices` holds the player's answers to
## questions(): Worker -> ProfessionDef.
static func plan(state: GameState, system: WorkerSystem, choices: Dictionary = {}) -> Dictionary[Worker, PlacedBuilding]:
	var result := _fill(state, system, choices, 0)
	if _village_covered(state, result):
		return result
	return _fill(state, system, choices, WorkPriorities.DEF.kept_free)


## Assigns everyone in the plan. Returns how many got a job.
static func apply(state: GameState, assignments: Dictionary[Worker, PlacedBuilding]) -> int:
	var count := 0
	for worker in assignments:
		if state.execute(AssignWorkerCommand.new(worker, assignments[worker])):
			count += 1
	return count


static func _fill(state: GameState, system: WorkerSystem, choices: Dictionary, kept: int) -> Dictionary[Worker, PlacedBuilding]:
	var result: Dictionary[Worker, PlacedBuilding] = {}
	var slots := _open_slots(state)
	var pool := _free_settlers(state, system)
	# Elders can't haul or build, so placing one never uses up a free pair of hands.
	var spare: int = pool.filter(func(w: Worker) -> bool: return not w.is_elder()).size() - kept
	for worker: Worker in choices:
		for slot in slots:
			if slot.building.type.required_profession != choices[worker] or not pool.has(worker):
				continue
			if not (worker.is_elder() or spare > 0) or not _can_take(system, worker, slot.building):
				continue
			result[worker] = slot.building
			spare -= 0 if worker.is_elder() else 1
			pool.erase(worker)
			slots.erase(slot)
			break
	var unreachable: Dictionary = {}
	while not slots.is_empty() and not pool.is_empty():
		var elders := pool.filter(func(w: Worker) -> bool: return w.is_elder()).size()
		var window := slots.slice(0, maxi(spare, 0) + elders)
		if window.is_empty():
			break
		var best := _best_pick(window, pool, spare, unreachable)
		if best == null:
			slots.erase(window[0])   # nobody can fill it: let the next place in
		elif not _can_take(system, best.worker, best.slot.building):
			unreachable[[best.worker, best.slot.building]] = true
		else:
			result[best.worker] = best.slot.building
			spare -= 0 if best.worker.is_elder() else 1
			pool.erase(best.worker)
			slots.erase(best.slot)
	return result


## The best settler for any of these places; on equal level and passion the earlier place wins.
static func _best_pick(window: Array[Slot], pool: Array[Worker], spare: int, unreachable: Dictionary) -> Pick:
	var best: Pick = null
	for position in window.size():
		var slot: Slot = window[position]
		var entrance := slot.building.entrance_cell()
		for worker in pool:
			if not worker.can_work_as(slot.building.type.required_profession) or unreachable.has([worker, slot.building]):
				continue
			if not worker.is_elder() and spare <= 0:
				continue
			var pick := Pick.new()
			pick.worker = worker
			pick.slot = slot
			var skill := WorkerRanking.skill_for(worker, slot.building)
			pick.level = worker.skills.level(skill)
			pick.passion = WorkerRanking.passion_weight(worker, skill)
			pick.speed = worker.stat(Stats.WORK_SPEED, skill)
			pick.distance = absi(worker.tile.x - entrance.x) + absi(worker.tile.y - entrance.y)
			if best == null or _beats(pick, best):
				best = pick
	return best


static func _beats(a: Pick, b: Pick) -> bool:
	if a.level != b.level:
		return a.level > b.level
	if not is_equal_approx(a.passion, b.passion):
		return a.passion > b.passion
	if a.slot != b.slot:
		return false   # `b` belongs to an earlier place
	if not is_equal_approx(a.speed, b.speed):
		return a.speed > b.speed
	return a.distance < b.distance


## The one free settler who is better than all others at this building's work, or null on a tie
## or if even the best has no level and no passion for it.
static func _stand_out(pool: Array[Worker], building: PlacedBuilding) -> Worker:
	var best: Worker = null
	var best_level := 0
	var best_passion := 1.0
	var tied := false
	for worker in pool:
		if not worker.can_work_as(building.type.required_profession):
			continue
		var skill := WorkerRanking.skill_for(worker, building)
		var level := worker.skills.level(skill)
		var passion := WorkerRanking.passion_weight(worker, skill)
		if level > best_level or (level == best_level and passion > best_passion):
			best = worker
			best_level = level
			best_passion = passion
			tied = false
		elif level == best_level and is_equal_approx(passion, best_passion):
			tied = true
	return null if tied else best


static func _skill_beats(worker: Worker, a: ProfessionDef, b: ProfessionDef) -> bool:
	var skill_a := worker.type.skills.for_profession(a)
	var skill_b := worker.type.skills.for_profession(b)
	if worker.skills.level(skill_a) != worker.skills.level(skill_b):
		return worker.skills.level(skill_a) > worker.skills.level(skill_b)
	var passion_a := WorkerRanking.passion_weight(worker, skill_a)
	var passion_b := WorkerRanking.passion_weight(worker, skill_b)
	if not is_equal_approx(passion_a, passion_b):
		return passion_a > passion_b
	return a.staffing_order < b.staffing_order


static func _open_slots(state: GameState) -> Array[Slot]:
	var slots: Array[Slot] = []
	var index := 0
	for building in state.buildings:
		# A school's seats make nothing, so the player picks its pupils.
		if building.type.required_profession == null or building.stop_reason != "" \
				or building.type.lesson_skills != null:
			continue
		var taken := state.assigned_workers(building).size()
		for i in state.free_slots(building):
			var slot := Slot.new()
			slot.building = building
			slot.turn = taken + i
			slot.order = building.type.required_profession.staffing_order
			slot.index = index
			slots.append(slot)
			index += 1
	slots.sort_custom(func(a: Slot, b: Slot) -> bool:
		if a.turn != b.turn:
			return a.turn < b.turn
		if a.order != b.order:
			return a.order < b.order
		return a.index < b.index)
	return slots


static func _free_settlers(state: GameState, system: WorkerSystem) -> Array[Worker]:
	return system.workers.filter(func(worker: Worker) -> bool:
		return state.workplace_of(worker) == null and worker.hero == &"" and not worker.is_child())


static func _can_take(system: WorkerSystem, worker: Worker, building: PlacedBuilding) -> bool:
	return system.can_reach(worker, building)


## True if a builder's workshop has a worker, or gets one in this plan.
static func _village_covered(state: GameState, assignments: Dictionary[Worker, PlacedBuilding]) -> bool:
	for building in state.buildings:
		var profession := building.type.required_profession
		if profession != null and profession.builds_for_village and not state.assigned_workers(building).is_empty():
			return true
	return assignments.values().any(func(building: PlacedBuilding) -> bool:
		return building.type.required_profession.builds_for_village)
