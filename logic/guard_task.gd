class_name GuardTask
extends WorkerTask
## A guard's turn: TO_PASTIME -> PASTIME at a watchtower or training at the barracks, TO_PASTIME
## from point to point on patrol, or TO_HOME -> AT_HOME off watch. Ends when their turn changes, so the next one is picked.

const SKILLS: Array[StringName] = [&"melee", &"defence"]

var role: GuardSystem.Role
var _guards: GuardSystem
var _place: PlacedBuilding
## Which point of the round a patrol walks to.
var _leg: int = 0


func _init(guard_system: GuardSystem, path_service: PathfindingService) -> void:
	_guards = guard_system
	service = path_service


func start() -> bool:
	role = _guards.role(worker)
	_place = _guards.place_of(worker)
	if role == GuardSystem.Role.PATROL:
		# Guards set off at different points of the round.
		_leg = (_guards.guards().find(worker) * 3) % _guards.route().size()
		return _next_leg()
	if _place == null or worker.tile == _place.entrance_cell():
		_arrive()
		return true
	if not WorkerWalk.plan_route_to(worker, _place, service):
		return false
	worker.enter_state(Worker.State.TO_HOME if role == GuardSystem.Role.REST else Worker.State.TO_PASTIME)
	return true


func on_arrived() -> void:
	if role != GuardSystem.Role.PATROL or not _next_leg():
		_arrive()


func tick(delta: float) -> void:
	if _guards.role(worker) != role or _guards.place_of(worker) != _place \
			or (worker.wants_to_eat() and worker.meal_planner.is_valid()):
		worker.finish_task()
		return
	var working := worker.state == Worker.State.PASTIME or role == GuardSystem.Role.PATROL
	if working and worker.type.skills != null:
		var def: CombatDef = load("res://data/combat.tres")
		for skill: SkillDef in worker.type.skills.skills:
			if skill.id in SKILLS:
				worker.skills.add_xp(skill, delta * def.guard_training_rate, worker.stat(Stats.XP_RATE, skill))


func revalidate() -> bool:
	if role == GuardSystem.Role.PATROL:
		if _next_leg():
			return true
		worker.finish_task()
		return false
	if worker.state == Worker.State.PASTIME or worker.state == Worker.State.AT_HOME \
			or (_place != null and WorkerWalk.plan_route_to(worker, _place, service)):
		return true
	worker.finish_task()
	return false


func label() -> String:
	match role:
		GuardSystem.Role.PATROL:
			return "On patrol"
		GuardSystem.Role.TOWER:
			return "Keeping lookout" if worker.state == Worker.State.PASTIME else "Going to the watchtower"
		GuardSystem.Role.TRAIN:
			return "Training" if worker.state == Worker.State.PASTIME else "Going to the barracks"
	return "Off watch"


func is_indoors() -> bool:
	return worker.state == Worker.State.AT_HOME


## Sets off for the next point of the round that can be reached. False if none can.
func _next_leg() -> bool:
	var points := _guards.route()
	for i in points.size():
		_leg = (_leg + 1) % points.size()
		if points[_leg] != worker.tile and WorkerWalk.plan_route_to_tile(worker, points[_leg], service):
			worker.enter_state(Worker.State.TO_PASTIME)
			return true
	return false


func _arrive() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.AT_HOME if role == GuardSystem.Role.REST else Worker.State.PASTIME)
