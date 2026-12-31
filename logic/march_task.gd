class_name MarchTask
extends WorkerTask
## A settler ordered to a spot: TO_POST (walk to `worker.post`) -> POSTED (stands there until
## released or given a new order). With no way there it holds where it is.


func _init(path_service: PathfindingService) -> void:
	service = path_service


func start() -> bool:
	worker.enter_state(Worker.State.TO_POST)
	_walk()
	return true


func on_arrived() -> void:
	_stand()


func revalidate() -> bool:
	if worker.state == Worker.State.TO_POST:
		_walk()
	return true


func label() -> String:
	return "Standing at post" if worker.state == Worker.State.POSTED else "Marching"


func _walk() -> void:
	if not service.is_walkable(worker.post):
		var near: Variant = service.nearest_walkable(worker.post)
		worker.post = near if near != null else worker.tile
	if worker.tile != worker.post and WorkerWalk.plan_route_to_tile(worker, worker.post, service):
		return
	worker.post = worker.tile
	_stand()


func _stand() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.walker.face(Vector2(worker.post_facing))
	worker.enter_state(Worker.State.POSTED)
