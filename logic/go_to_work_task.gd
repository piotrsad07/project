class_name GoToWorkTask
extends WorkerTask
## An assigned worker's base task: TO_WORKPLACE (walk to its building's door) -> AT_WORKPLACE
## (inside, where it makes the building produce) until it gets other work or is unassigned.
## A woodcutter coming home with logs puts them in on arrival.
## With no way to the door it waits and tries again (retry()).


func _init(path_service: PathfindingService) -> void:
	service = path_service


func start() -> bool:
	worker.enter_state(Worker.State.TO_WORKPLACE)
	_walk()
	return true


func on_arrived() -> void:
	worker.route = []
	_go_inside()


func revalidate() -> bool:
	if worker.state == Worker.State.TO_WORKPLACE:
		_walk()   # no way yet: it waits and retries (it keeps its workplace)
	return true


## Tries again to find a way to the door, if it has none. True if walking or inside.
func retry() -> bool:
	if worker.state == Worker.State.TO_WORKPLACE and worker.route.is_empty():
		return _walk()
	return true


func label() -> String:
	if worker.state == Worker.State.AT_WORKPLACE:
		var status := worker.workplace.status
		return "Idle: %s" % status.to_lower() if status != "" else "Working inside"
	return WorkerText.carrying_text(worker) if worker.carried_amount > 0 else "Going to work"


func destination() -> PlacedBuilding:
	return worker.workplace


func _walk() -> bool:
	if worker.tile == worker.workplace.entrance_cell():
		worker.route = []
		worker.route_changed.emit()
		_go_inside()
		return true
	if WorkerWalk.plan_route_to(worker, worker.workplace, service):
		return true
	worker.route = []
	worker.route_changed.emit()
	return false


## Inside: carried logs go into the room promised for them.
func _go_inside() -> void:
	if worker.carried_amount > 0 and worker.job == null:
		worker.workplace.storage.receive_reserved(worker.carried_resource, worker.carried_amount)
		worker.carried_amount = 0
		worker.carried_resource = null
	worker.enter_state(Worker.State.AT_WORKPLACE)
