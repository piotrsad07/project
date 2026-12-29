class_name SchoolTask
extends WorkerTask
## A child's day at school: TO_SCHOOL (walk to the door) -> AT_SCHOOL (sit inside) until
## work hours end, they are hungry, or there is nothing left to learn.

var school: PlacedBuilding
var _state: GameState
var _system: WorkerSystem


func _init(target: PlacedBuilding, state: GameState, system: WorkerSystem, path_service: PathfindingService) -> void:
	school = target
	_state = state
	_system = system
	service = path_service


func start() -> bool:
	if worker.tile == school.entrance_cell():
		_sit_down()
		return true
	if not WorkerWalk.plan_route_to(worker, school, service):
		return false
	worker.enter_state(Worker.State.TO_SCHOOL)
	return true


func on_arrived() -> void:
	_sit_down()


func tick(_delta: float) -> void:
	var off_duty := _system.routine != null and _system.routine.is_off_duty(worker)
	if off_duty or not _still_wanted() or worker.wants_to_eat() and worker.meal_planner.is_valid():
		worker.finish_task()


func revalidate() -> bool:
	if _state.buildings.has(school):
		if worker.state == Worker.State.AT_SCHOOL or WorkerWalk.plan_route_to(worker, school, service):
			return true
	worker.finish_task()
	return false


func label() -> String:
	return "At school" if worker.state == Worker.State.AT_SCHOOL else "Going to school"


func destination() -> PlacedBuilding:
	return school


func is_indoors() -> bool:
	return worker.state == Worker.State.AT_SCHOOL


func _still_wanted() -> bool:
	return _state.buildings.has(school) and Schooling.can_attend(worker, school) \
			and Schooling.free_seats(_state, _system, school) >= 0


func _sit_down() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.AT_SCHOOL)
