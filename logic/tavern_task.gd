class_name TavernTask
extends WorkerTask
## An evening out: TO_TAVERN (walk to the door) -> AT_TAVERN (sit inside) until the evening
## ends, then home to bed. A visit gives no bonus yet.

var tavern: PlacedBuilding
var routine: DailyRoutine


func _init(target: PlacedBuilding, daily_routine: DailyRoutine, path_service: PathfindingService) -> void:
	tavern = target
	routine = daily_routine
	service = path_service


func start() -> bool:
	if worker.tile == tavern.entrance_cell():
		_sit_down()
		return true
	if not WorkerWalk.plan_route_to(worker, tavern, service):
		return false
	worker.enter_state(Worker.State.TO_TAVERN)
	return true


func on_arrived() -> void:
	_sit_down()


func tick(_delta: float) -> void:
	if routine.phase(worker) != DailyRoutine.Phase.EVENING:
		_leave()


## The tavern is gone or cut off: go home instead.
func revalidate() -> bool:
	if routine.is_standing(tavern):
		if worker.state == Worker.State.AT_TAVERN or WorkerWalk.plan_route_to(worker, tavern, service):
			return true
	_leave()
	return false


func label() -> String:
	return "At the tavern" if worker.state == Worker.State.AT_TAVERN else "Going to the tavern"


func destination() -> PlacedBuilding:
	return tavern


func is_indoors() -> bool:
	return worker.state == Worker.State.AT_TAVERN


func _sit_down() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.AT_TAVERN)
	routine.tavern_visited.emit(worker, tavern)


func _leave() -> void:
	worker.finish_task(HomeTask.new(routine, service) if routine.is_off_duty(worker) else null)
