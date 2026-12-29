class_name Schooling
extends RefCounted
## Schools and libraries. A school's seats are its worker places: assigned adults come first,
## and children old enough fill the free ones by themselves during work hours. A library raises
## the cap of skills without a passion. Numbers: BuildingDef. No nodes.


static func tick(state: GameState, system: WorkerSystem, delta: float) -> void:
	var open_cap := 0
	for building in state.buildings:
		if building.is_under_construction():
			continue
		open_cap = maxi(open_cap, building.type.open_skill_cap)
		if building.type.lesson_skills == null or building.work_paused:
			continue
		var pupils := system.workers_inside(building)
		building.set_status("No lesson picked" if building.lesson == null and not pupils.is_empty() else "")
		for child in children_at(system, building):
			if child.state == Worker.State.AT_SCHOOL:
				pupils.append(child)
		for pupil in pupils:
			teach(pupil, building, delta)
	for worker in system.workers:
		if worker.skills.open_cap != open_cap:
			worker.skills.open_cap = open_cap
			worker.refresh_move_speed()


static func teach(pupil: Worker, school: PlacedBuilding, delta: float) -> void:
	if not can_learn(pupil, school) or pupil.environment_multiplier <= 0.0:
		return
	var def := school.type
	var rate := def.teaching_rate * (def.child_teaching_multiplier if pupil.is_child() else 1.0)
	pupil.skills.add_xp(school.lesson, delta * rate, pupil.stat(Stats.XP_RATE, school.lesson))


## True while the school has something to teach this settler.
static func can_learn(pupil: Worker, school: PlacedBuilding) -> bool:
	return school.lesson != null \
			and pupil.skills.level(school.lesson) < mini(school.type.teaches_up_to, pupil.skills.cap(school.lesson))


static func children_at(system: WorkerSystem, school: PlacedBuilding) -> Array[Worker]:
	return system.workers.filter(func(worker: Worker) -> bool:
		return worker.task is SchoolTask and (worker.task as SchoolTask).school == school)


## Seats left for children (negative = adults were assigned after the children sat down).
static func free_seats(state: GameState, system: WorkerSystem, school: PlacedBuilding) -> int:
	return school.worker_places() - state.assigned_workers(school).size() - children_at(system, school).size()


static func can_attend(child: Worker, school: PlacedBuilding) -> bool:
	return child.is_child() and not child.is_ill() and child.age >= school.type.school_age \
			and not school.is_under_construction() and not school.work_paused and can_learn(child, school)


## Sends an idle child to the first school with a free seat and something to teach them.
static func send(state: GameState, system: WorkerSystem, child: Worker, service: PathfindingService) -> void:
	if child.state != Worker.State.IDLE or child.environment_multiplier <= 0.0:
		return
	for building in state.buildings:
		if building.type.lesson_skills != null and can_attend(child, building) \
				and free_seats(state, system, building) > 0 \
				and child.begin(SchoolTask.new(building, state, system, service)):
			return
