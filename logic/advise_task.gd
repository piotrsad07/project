class_name AdviseTask
extends WorkerTask
## A hero at their place: TO_PASTIME (walk to the Hall or barracks) -> PASTIME (at the door) until
## the working day ends or they are hungry.

var _hall: PlacedBuilding


func _init(hall: PlacedBuilding, path_service: PathfindingService) -> void:
	_hall = hall
	service = path_service


func start() -> bool:
	if worker.tile == _hall.entrance_cell():
		_arrive()
		return true
	if not WorkerWalk.plan_route_to(worker, _hall, service):
		return false
	worker.enter_state(Worker.State.TO_PASTIME)
	return true


func on_arrived() -> void:
	_arrive()


func tick(_delta: float) -> void:
	if (worker.routine != null and worker.routine.is_off_duty(worker)) \
			or (worker.wants_to_eat() and worker.meal_planner.is_valid()):
		worker.finish_task()


func revalidate() -> bool:
	if worker.state == Worker.State.PASTIME or WorkerWalk.plan_route_to(worker, _hall, service):
		return true
	worker.finish_task()
	return false


func label() -> String:
	if _hall.type.is_barracks:
		return "At the barracks" if worker.state == Worker.State.PASTIME else "Going to the barracks"
	return "Advising in the Hall" if worker.state == Worker.State.PASTIME else "Going to the Hall"


func _arrive() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.PASTIME)
