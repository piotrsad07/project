class_name FirstSteps
extends RefCounted
## Which of the First steps the village has taken. Worked out live, nothing is saved.


static func is_done(step: FirstStepDef, state: GameState, system: WorkerSystem) -> bool:
	for building in state.buildings:
		if building.type.id not in step.building_ids or building.is_under_construction():
			continue
		if not step.needs_worker or _has_worker(system, building):
			return true
	return false


static func done_count(guide: GuideDef, state: GameState, system: WorkerSystem) -> int:
	var count := 0
	for step in guide.steps:
		if is_done(step, state, system):
			count += 1
	return count


static func _has_worker(system: WorkerSystem, building: PlacedBuilding) -> bool:
	for worker in system.workers:
		if worker.workplace == building:
			return true
	return false
