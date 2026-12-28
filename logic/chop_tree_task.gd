class_name ChopTreeTask
extends WorkerTask
## A woodcutter chops a tree it has claimed: TO_TREE (walk next to it) -> CHOPPING for the
## tree's chop_time_seconds -> the tree becomes a stump with a log pile owned by this worker,
## and the worker goes on with a FetchLogsTask.

var tree_cell: Vector2i
var _path: Array[Vector2i]
var _trees: TreeService


## `path` leads to a tile beside the tree (from TreeService.find_nearest).
func _init(cell: Vector2i, path: Array[Vector2i], trees: TreeService, path_service: PathfindingService) -> void:
	tree_cell = cell
	_path = path
	_trees = trees
	service = path_service


func start() -> bool:
	worker.tree_cell = tree_cell
	worker.chop_progress = 0.0
	if _path.size() <= 1:
		worker.route = []
		worker.route_changed.emit()
		worker.enter_state(Worker.State.CHOPPING)
		return true
	worker.enter_state(Worker.State.TO_TREE)
	worker.route = PathSmoother.smooth(_path, service)
	worker.route_changed.emit()
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_TREE:
		worker.route = []
		worker.enter_state(Worker.State.CHOPPING)


func tick(delta: float) -> void:
	if worker.state != Worker.State.CHOPPING:
		return
	var tree := _trees.tree_at(tree_cell)
	if tree == null:
		worker.finish_task()   # the tree is gone
		return
	worker.chop_progress += worker.work_progress(delta)
	if worker.chop_progress < tree.chop_time_seconds:
		return
	worker.log_pile = _trees.chop(tree_cell, worker.tile, worker)
	worker.chop_progress = 0.0
	worker.deed_done.emit(EarnedNameDef.Deed.TREES_FELLED, 1)
	worker.finish_task(FetchLogsTask.new(service))


## With no way to the tree any more it gives the tree up and goes back to work.
func revalidate() -> bool:
	if worker.state == Worker.State.CHOPPING or WorkerWalk.plan_route_next_to(worker, tree_cell, service):
		return true
	_trees.release(tree_cell)
	worker.finish_task()
	return false


func cancel() -> void:
	if _trees.reserved_by(tree_cell) == worker:
		_trees.release(tree_cell)


func label() -> String:
	return "Chopping" if worker.state == Worker.State.CHOPPING else "Going to tree"
