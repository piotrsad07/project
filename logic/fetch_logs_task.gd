class_name FetchLogsTask
extends WorkerTask
## A woodcutter takes logs from its own log pile: TO_LOGS (walk to the pile's entrance; skipped
## when already there) -> AT_LOGS (take as much as it can carry and its building has room for,
## promising that room) -> carries them home with a GoToWorkTask, which puts them in.


func _init(path_service: PathfindingService) -> void:
	service = path_service


func start() -> bool:
	var pile := worker.log_pile
	if worker.tile == pile.entrance_cell():
		worker.route = []
		worker.route_changed.emit()
		worker.enter_state(Worker.State.AT_LOGS)
		return true
	if not WorkerWalk.plan_route_to(worker, pile, service):
		worker.finish_task()   # no way to the pile: stay at work and try later
		return false
	worker.enter_state(Worker.State.TO_LOGS)
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_LOGS:
		worker.route = []
		worker.enter_state(Worker.State.AT_LOGS)


## At the pile (the frame after arriving, so the arrival can be seen).
func tick(_delta: float) -> void:
	if worker.state == Worker.State.AT_LOGS:
		_pick_up()


func revalidate() -> bool:
	if worker.state == Worker.State.AT_LOGS or WorkerWalk.plan_route_to(worker, worker.log_pile, service):
		return true
	worker.finish_task()
	return false


func label() -> String:
	return "Fetching logs"


func destination() -> PlacedBuilding:
	return worker.log_pile


## Takes min(carry capacity, logs left, room at home) and walks home with them. With nothing
## to take or no room it walks home empty-handed.
func _pick_up() -> void:
	var pile := worker.log_pile
	var resources := pile.storage.resources_inside() if pile != null else ([] as Array[ResourceDef])
	if not resources.is_empty():
		var resource := resources[0]
		var amount := mini(worker.carry_capacity(), mini(pile.storage.available_to_take(resource),
				worker.workplace.storage.free_space(resource)))
		if amount > 0:
			pile.storage.remove_available(resource, amount)
			worker.workplace.storage.reserve_space(resource, amount)
			worker.carried_resource = resource
			worker.carried_amount = amount
	worker.finish_task()   # home (GoToWorkTask), carrying what it took
