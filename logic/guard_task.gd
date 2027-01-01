class_name GuardTask
extends WorkerTask
## A guard's turn: TO_PASTIME -> PASTIME at a watchtower or training at the barracks, or
## TO_HOME -> AT_HOME off watch. Ends when their turn changes, so the next one is picked.

const SKILLS: Array[StringName] = [&"melee", &"defence"]

var role: GuardSystem.Role
var _guards: GuardSystem
var _place: PlacedBuilding


func _init(guard_system: GuardSystem, path_service: PathfindingService) -> void:
	_guards = guard_system
	service = path_service


func start() -> bool:
	role = _guards.role(worker)
	_place = _guards.place_of(worker)
	if _place == null or worker.tile == _place.entrance_cell():
		_arrive()
		return true
	if not WorkerWalk.plan_route_to(worker, _place, service):
		return false
	worker.enter_state(Worker.State.TO_HOME if role == GuardSystem.Role.REST else Worker.State.TO_PASTIME)
	return true


func on_arrived() -> void:
	_arrive()


func tick(delta: float) -> void:
	if _guards.role(worker) != role or _guards.place_of(worker) != _place \
			or (worker.wants_to_eat() and worker.meal_planner.is_valid()):
		worker.finish_task()
		return
	if worker.state == Worker.State.PASTIME and worker.type.skills != null:
		var def: CombatDef = load("res://data/combat.tres")
		for skill: SkillDef in worker.type.skills.skills:
			if skill.id in SKILLS:
				worker.skills.add_xp(skill, delta * def.guard_training_rate, worker.stat(Stats.XP_RATE, skill))


func revalidate() -> bool:
	if worker.state == Worker.State.PASTIME or worker.state == Worker.State.AT_HOME \
			or (_place != null and WorkerWalk.plan_route_to(worker, _place, service)):
		return true
	worker.finish_task()
	return false


func label() -> String:
	match role:
		GuardSystem.Role.TOWER:
			return "Keeping lookout" if worker.state == Worker.State.PASTIME else "Going to the watchtower"
		GuardSystem.Role.TRAIN:
			return "Training" if worker.state == Worker.State.PASTIME else "Going to the barracks"
	return "Off watch"


func is_indoors() -> bool:
	return worker.state == Worker.State.AT_HOME


func _arrive() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.AT_HOME if role == GuardSystem.Role.REST else Worker.State.PASTIME)
