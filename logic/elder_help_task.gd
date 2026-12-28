class_name ElderHelpTask
extends WorkerTask
## A free elder keeps a working settler company: TO_HELP (walk over) -> HELPING (stand by) until
## nobody is working within LifeDef.elder_reach any more, or the elder is hungry. The faster work
## near an elder comes from VillageLife, whatever the elder is doing.

var _target: Worker
var _system: WorkerSystem


func _init(target: Worker, system: WorkerSystem, path_service: PathfindingService) -> void:
	_target = target
	_system = system
	service = path_service


## The closest settler who is working on the spot, elders and children aside (null if none).
static func nearest_working(elder: Worker, workers: Array[Worker]) -> Worker:
	var best: Worker = null
	for other in workers:
		if other == elder or other.is_child() or other.is_elder() or not other.is_working():
			continue
		if best == null or elder.tile.distance_squared_to(other.tile) < elder.tile.distance_squared_to(best.tile):
			best = other
	return best


func start() -> bool:
	if _is_near(_target):
		_stand()
		return true
	if not WorkerWalk.plan_route_next_to(worker, _target.tile, service):
		return false
	worker.enter_state(Worker.State.TO_HELP)
	return true


func on_arrived() -> void:
	_stand()


func tick(_delta: float) -> void:
	if worker.wants_to_eat() and worker.meal_planner.is_valid() and _system.food_finder.has_food():
		worker.finish_task()
		return
	if worker.state != Worker.State.HELPING:
		return
	var nearest := nearest_working(worker, _system.workers)
	if nearest == null or not _is_near(nearest):
		worker.finish_task()


func revalidate() -> bool:
	if worker.state == Worker.State.HELPING or WorkerWalk.plan_route_next_to(worker, _target.tile, service):
		return true
	worker.drop_task()
	return false


func label() -> String:
	return "Helping those nearby" if worker.state == Worker.State.HELPING else "Going to lend a hand"


func _is_near(other: Worker) -> bool:
	return Vector2(other.tile - worker.tile).length() <= worker.life_def.elder_reach


func _stand() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.HELPING)
