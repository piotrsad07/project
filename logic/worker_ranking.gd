class_name WorkerRanking
extends RefCounted
## Who could work in a building, best first: by level in the skill the job trains, then by
## progress to the next level, then settlers without a job before employed ones, then by name.


## Every settler who could be assigned to `building` and doesn't work there yet.
static func candidates(state: GameState, workers: Array[Worker], building: PlacedBuilding) -> Array[Worker]:
	var result: Array[Worker] = workers.filter(func(worker: Worker) -> bool:
		return state.workplace_of(worker) != building and worker.can_work_as(building.type.required_profession))
	result.sort_custom(func(a: Worker, b: Worker) -> bool: return _is_better(state, building, a, b))
	return result


## The skill this worker would train in this building (null if none).
static func skill_for(worker: Worker, building: PlacedBuilding) -> SkillDef:
	if worker.type.skills == null:
		return null
	return worker.type.skills.for_profession(building.type.required_profession)


## How much a settler likes this work: the passion's experience speed (1.0 without one).
static func passion_weight(worker: Worker, skill: SkillDef) -> float:
	var passion := worker.skills.passion_of(skill)
	return passion.xp_multiplier if passion != null else 1.0


static func _is_better(state: GameState, building: PlacedBuilding, a: Worker, b: Worker) -> bool:
	var skill_a := skill_for(a, building)
	var skill_b := skill_for(b, building)
	var level_a := a.skills.level(skill_a)
	var level_b := b.skills.level(skill_b)
	if level_a != level_b:
		return level_a > level_b
	var progress_a := a.skills.level_progress(skill_a)
	var progress_b := b.skills.level_progress(skill_b)
	if not is_equal_approx(progress_a, progress_b):
		return progress_a > progress_b
	var free_a := state.workplace_of(a) == null
	if free_a != (state.workplace_of(b) == null):
		return free_a
	return a.display_name < b.display_name
