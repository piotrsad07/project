class_name ClearingService
extends RefCounted
## Clearing the marked trees and stumps: which mark a worker takes next, who has claimed
## which (so two never clear the same one, and woodcutters leave a claimed tree alone), and
## what clearing gives. A tree gives its wood as a log pile for haulers; a stump gives nothing.
## Either way the tile becomes grass.

var _state: GameState
var _service: PathfindingService
var _trees: TreeService
var _claims: Dictionary[Vector2i, Worker] = {}


func _init(state: GameState, service: PathfindingService, trees: TreeService) -> void:
	_state = state
	_service = service
	_trees = trees
	_trees.taken_elsewhere = is_claimed
	_state.tile_changed.connect(_on_tile_changed)


func is_claimed(cell: Vector2i) -> bool:
	return _claims.has(cell)


## True if the tile is still marked and nothing lies on it (a log pile is hauled away first).
func is_ready(cell: Vector2i) -> bool:
	return _state.clearing.has(cell) and _state.building_at(cell) == null


## Claims the marked tile cheapest to walk next to and returns the task for it, or null.
func take(worker: Worker) -> ClearTileTask:
	var candidates: Array[Vector2i] = []
	for cell in _state.clearing.cells():
		if is_ready(cell) and not _claims.has(cell) and not _trees.is_reserved(cell) and _has_open_side(cell):
			candidates.append(cell)
	var from := worker.tile
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a - from).length_squared() < Vector2(b - from).length_squared())
	var best_cell := Vector2i.ZERO
	var best_path: Array[Vector2i] = []
	var best_cost := INF
	for cell in candidates:
		# No route can be cheaper than a straight walk, so farther marks need no search.
		if maxf(Vector2(cell - from).length() - 1.0, 0.0) * _service.min_weight() > best_cost:
			break
		var path := _service.find_path_next_to(from, cell)
		if not path.is_empty() and _service.path_cost(path) < best_cost:
			best_cost = _service.path_cost(path)
			best_cell = cell
			best_path = path
	if best_path.is_empty():
		return null
	_claims[best_cell] = worker
	return ClearTileTask.new(best_cell, best_path, self, _service)


## Sends a grown-up who is free to help to clear something. False if there is nothing to do.
func try_give(worker: Worker) -> bool:
	if not worker.can_help():
		return false
	if worker.carried_amount > 0 or (worker.routine != null and worker.routine.is_off_duty(worker)):
		return false
	var task := take(worker)
	return task != null and worker.begin(task)


func release(cell: Vector2i, worker: Worker) -> void:
	if _claims.get(cell) == worker:
		_claims.erase(cell)


## Drops claims of workers who are gone (they died) or do something else now.
func release_stale(workers: Array[Worker]) -> void:
	for cell: Vector2i in _claims.keys():
		var worker: Worker = _claims[cell]
		var task := worker.task as ClearTileTask
		if not workers.has(worker) or task == null or task.cell != cell:
			_claims.erase(cell)


## Seconds of work this tile needs: a tree is chopped down and its stump dug out.
func work_needed(cell: Vector2i) -> float:
	var tree := _trees.tree_at(cell)
	var stump_seconds := _state.rules.stump_clear_seconds
	return stump_seconds + (tree.chop_time_seconds if tree != null else 0.0)


## Clears the tile; `stand` is where the worker stands (the log pile's door faces it).
func clear(cell: Vector2i, stand: Vector2i, worker: Worker) -> void:
	var tree := _trees.tree_at(cell)
	var sacred := _state.grove.has(cell) and _state.grove.def() != null
	var richness := _state.grove.def().wood_multiplier if sacred else 1.0
	_claims.erase(cell)
	_state.set_tile(cell, MapData.Tile.GRASS)   # also takes the mark off
	if tree == null:
		return
	var amount := roundi(tree.wood_amount * richness * worker.stat(Stats.YIELD))
	var goods: Dictionary[ResourceDef, int] = {tree.yields: maxi(amount, 1)}
	_state.ledger.record_all(DailyLedger.MADE, goods)
	ProducedGoods.record(_state, worker.workplace, worker, tree.yields, goods[tree.yields])
	var pile := _state.add_pile(tree.pile_type, cell, 0, goods)
	_trees.open_pile_door(pile, stand)


func _has_open_side(cell: Vector2i) -> bool:
	for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _service.is_walkable(cell + side):
			return true
	return false


## A tile that is no longer a tree or stump (cleared, or a sapling or field came) loses its mark.
func _on_tile_changed(cell: Vector2i) -> void:
	if _state.clearing.has(cell) and not ClearingMarks.can_mark(_state.map, cell):
		var gone: Array[Vector2i] = [cell]
		_state.clearing.remove(gone)
