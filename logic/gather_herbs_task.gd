class_name GatherHerbsTask
extends WorkerTask
## The healer gathers herbs: TO_HERBS (walk next to a tree) -> GATHERING_HERBS for the work's
## gather_time_seconds -> carries the herbs home (GoToWorkTask puts them in on arrival).

var tree_cell: Vector2i
var _work: GatherHerbsWork
var _path: Array[Vector2i]
var _progress: float = 0.0


## `path` leads to a tile beside the tree (from TreeService.find_nearest).
func _init(work: GatherHerbsWork, cell: Vector2i, path: Array[Vector2i], path_service: PathfindingService) -> void:
	_work = work
	tree_cell = cell
	_path = path
	service = path_service


func start() -> bool:
	worker.herb_cell = tree_cell
	_progress = 0.0
	if _path.size() <= 1:
		worker.route = []
		worker.route_changed.emit()
		worker.enter_state(Worker.State.GATHERING_HERBS)
		return true
	worker.enter_state(Worker.State.TO_HERBS)
	worker.route = PathSmoother.smooth(_path, service)
	worker.route_changed.emit()
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_HERBS:
		worker.route = []
		worker.enter_state(Worker.State.GATHERING_HERBS)


func tick(delta: float) -> void:
	if worker.state != Worker.State.GATHERING_HERBS:
		return
	_progress += worker.work_progress(delta)
	if _progress < _work.gather_time_seconds:
		return
	var amount := mini(_work.herbs_per_trip, worker.carry_capacity())
	var home := worker.workplace
	if home != null and home.storage.free_space(_work.herbs) >= amount:
		home.storage.reserve_space(_work.herbs, amount)
		worker.carried_resource = _work.herbs
		worker.carried_amount = amount
		worker.gathered.emit(_work.herbs, amount)
	worker.finish_task()


func revalidate() -> bool:
	if worker.state == Worker.State.GATHERING_HERBS or WorkerWalk.plan_route_next_to(worker, tree_cell, service):
		return true
	worker.finish_task()
	return false


func label() -> String:
	return "Gathering herbs" if worker.state == Worker.State.GATHERING_HERBS else "Looking for herbs"
