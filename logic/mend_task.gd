class_name MendTask
extends WorkerTask
## Repairing fire damage: TO_PICKUP (walk to the door) -> WORKING until the building is whole.
## Costs no materials. Stops at the end of the working day or if the building burns again.

var target: PlacedBuilding
var _fire: FireDef


func _init(building: PlacedBuilding, fire_def: FireDef, path_service: PathfindingService) -> void:
	target = building
	_fire = fire_def
	service = path_service


func start() -> bool:
	if not WorkerWalk.plan_route_to(worker, target, service):
		return false
	worker.enter_state(Worker.State.TO_PICKUP)
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_PICKUP:
		worker.route = []
		worker.enter_state(Worker.State.WORKING)


func tick(delta: float) -> void:
	if not target.needs_repair() or (worker.routine != null and worker.routine.is_off_duty(worker)):
		worker.finish_task()
		return
	if worker.state != Worker.State.WORKING:
		return
	target.fire_damage = maxf(target.fire_damage - worker.work_progress(delta) / _fire.repair_seconds, 0.0)
	if target.fire_damage == 0.0:
		worker.finish_task()


func revalidate() -> bool:
	if worker.state == Worker.State.WORKING or WorkerWalk.plan_route_to(worker, target, service):
		return true
	worker.drop_task()
	return false


func label() -> String:
	return "Repairing" if worker.state == Worker.State.WORKING else "Going to repair"


func destination() -> PlacedBuilding:
	return target
