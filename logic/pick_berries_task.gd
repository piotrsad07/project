class_name PickBerriesTask
extends WorkerTask
## A forager picks a bush it has claimed: TO_BUSH (walk next to it) -> PICKING for the bush's
## pick_time_seconds -> the bush becomes empty and the worker carries the berries straight
## home (there is no pile). Room for them is promised at the workplace first; GoToWorkTask puts
## them in on arrival.

var bush_cell: Vector2i
var _path: Array[Vector2i]
var _bushes: BushService
## Seconds spent picking so far.
var _progress: float = 0.0


## `path` leads to a tile beside the bush (from BushService.find_nearest).
func _init(cell: Vector2i, path: Array[Vector2i], bushes: BushService, path_service: PathfindingService) -> void:
	bush_cell = cell
	_path = path
	_bushes = bushes
	service = path_service


func start() -> bool:
	worker.bush_cell = bush_cell
	_progress = 0.0
	if _path.size() <= 1:
		worker.route = []
		worker.route_changed.emit()
		worker.enter_state(Worker.State.PICKING)
		return true
	worker.enter_state(Worker.State.TO_BUSH)
	worker.route = PathSmoother.smooth(_path, service)
	worker.route_changed.emit()
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_BUSH:
		worker.route = []
		worker.enter_state(Worker.State.PICKING)


func tick(delta: float) -> void:
	if worker.state != Worker.State.PICKING:
		return
	var bush := _bushes.bush_at(bush_cell)
	if bush == null:
		worker.finish_task()   # the bush is gone (someone else picked it)
		return
	_progress += worker.work_progress(delta)
	if _progress < bush.pick_time_seconds:
		return
	var amount := mini(bush.berries_per_harvest, worker.carry_capacity())
	var home := worker.workplace
	if home == null or home.storage.free_space(bush.yields) < amount:
		_bushes.release(bush_cell)
		worker.finish_task()   # full: leave the bush and wait inside, where it can eat
		return
	_bushes.pick(bush_cell)
	home.storage.reserve_space(bush.yields, amount)
	worker.carried_resource = bush.yields
	worker.carried_amount = amount
	worker.gathered.emit(bush.yields, amount)
	worker.finish_task()   # home (GoToWorkTask), carrying the berries


## With no way to the bush any more it gives the bush up and goes back to work.
func revalidate() -> bool:
	if worker.state == Worker.State.PICKING or WorkerWalk.plan_route_next_to(worker, bush_cell, service):
		return true
	_bushes.release(bush_cell)
	worker.finish_task()
	return false


func cancel() -> void:
	if _bushes.reserved_by(bush_cell) == worker:
		_bushes.release(bush_cell)


func label() -> String:
	if _bushes is MushroomService:
		return "Picking mushrooms" if worker.state == Worker.State.PICKING else "Going to mushrooms"
	return "Picking berries" if worker.state == Worker.State.PICKING else "Going to bushes"
