class_name ClearTileTask
extends WorkerTask
## A worker clears a marked tree or stump it has claimed: TO_CLEAR (walk next to it) ->
## CLEARING -> the tile becomes grass (ClearingService.clear). Unmarking it stops the work.

var cell: Vector2i
## Called when done, to get the next task straight away (builders); may return null.
var next_task: Callable = Callable()
var _path: Array[Vector2i]
var _clearing: ClearingService
var _progress: float = 0.0


## `path` leads to a tile beside the marked one.
func _init(marked: Vector2i, path: Array[Vector2i], clearing: ClearingService, path_service: PathfindingService) -> void:
	cell = marked
	_path = path
	_clearing = clearing
	service = path_service


func start() -> bool:
	if _path.size() <= 1:
		worker.route = []
		worker.route_changed.emit()
		worker.enter_state(Worker.State.CLEARING)
		return true
	worker.enter_state(Worker.State.TO_CLEAR)
	worker.route = PathSmoother.smooth(_path, service)
	worker.route_changed.emit()
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_CLEAR:
		worker.route = []
		worker.enter_state(Worker.State.CLEARING)


func tick(delta: float) -> void:
	if not _clearing.is_ready(cell):
		_end()   # unmarked, or something lies there now
		return
	if worker.state != Worker.State.CLEARING:
		return
	_progress += worker.work_progress(delta)
	if _progress < _clearing.work_needed(cell):
		return
	_clearing.clear(cell, worker.tile, worker)
	_end()


func revalidate() -> bool:
	if worker.state == Worker.State.CLEARING or WorkerWalk.plan_route_next_to(worker, cell, service):
		return true
	worker.finish_task()
	return false


func cancel() -> void:
	_clearing.release(cell, worker)


func label() -> String:
	return "Clearing" if worker.state == Worker.State.CLEARING else "Going to clear"


## Meals and the end of the day come first; otherwise on to the next thing.
func _end() -> void:
	_clearing.release(cell, worker)
	var off_duty := worker.routine != null and worker.routine.is_off_duty(worker)
	if next_task.is_valid() and not off_duty and not worker.wants_to_eat():
		worker.finish_task(next_task.call())
	else:
		worker.finish_task()
