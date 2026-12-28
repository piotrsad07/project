class_name PlantTreeTask
extends WorkerTask
## A forester plants a sapling on a spot it has claimed (PlantingSpots): TO_SPOT (walk to a
## tile beside it, never onto it) -> PLANTING for `plant_time` seconds -> the tile becomes the
## tree's sapling and the worker goes back to its workplace.

## The tile being planted.
var spot: Vector2i
## Seconds spent planting so far.
var progress: float = 0.0

var _path: Array[Vector2i]
var _tree: TreeDef
var _plant_time: float
var _spots: PlantingSpots


## `path` leads to a tile beside the spot (from PlantingSpots.find_nearest).
func _init(cell: Vector2i, path: Array[Vector2i], tree_def: TreeDef, plant_time: float, planting: PlantingSpots, path_service: PathfindingService) -> void:
	spot = cell
	_path = path
	_tree = tree_def
	_plant_time = plant_time
	_spots = planting
	service = path_service


func start() -> bool:
	progress = 0.0
	if _path.size() <= 1:
		worker.route = []
		worker.route_changed.emit()
		_begin_planting()
		return true
	worker.enter_state(Worker.State.TO_SPOT)
	worker.route = PathSmoother.smooth(_path, service)
	worker.route_changed.emit()
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_SPOT:
		worker.route = []
		_begin_planting()


func tick(delta: float) -> void:
	if worker.state != Worker.State.PLANTING:
		return
	if not _spots.can_still_plant(spot):
		cancel()   # something was built there meanwhile
		worker.finish_task()
		return
	progress += worker.work_progress(delta)
	if progress < _plant_time:
		return
	_spots.plant(spot, _tree)
	worker.finish_task()


## With no way to the spot any more it gives the spot up and goes back to work.
func revalidate() -> bool:
	if worker.state == Worker.State.PLANTING or WorkerWalk.plan_route_next_to(worker, spot, service):
		return true
	cancel()
	worker.finish_task()
	return false


func cancel() -> void:
	if _spots.reserved_by(spot) == worker:
		_spots.release(spot)


func label() -> String:
	return "Planting" if worker.state == Worker.State.PLANTING else "Going to plant"


## Stands beside the spot, facing it, and starts planting.
func _begin_planting() -> void:
	worker.enter_state(Worker.State.PLANTING)
	worker.walker.face(Vector2(spot - worker.tile))
