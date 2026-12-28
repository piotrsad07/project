class_name MineDepositTask
extends WorkerTask
## A quarry or pit worker mines a deposit tile (stone, clay, sand) it has claimed: TO_ROCK (walk next to it) -> MINING for
## the deposit's mine_time_seconds -> the tile becomes plain ground and the worker carries the
## stone straight home (no pile). Room is promised at the workplace first; GoToWorkTask puts
## the stone in on arrival.

var rock_cell: Vector2i
var _path: Array[Vector2i]
var _deposits: DepositService
## Seconds spent mining so far.
var _progress: float = 0.0
## What the tile holds (for the label); kept because the tile turns to ground when mined.
var _kind: DepositDef


## `path` leads to a tile beside the stone (from DepositService.find_nearest).
func _init(cell: Vector2i, path: Array[Vector2i], deposits: DepositService, path_service: PathfindingService) -> void:
	rock_cell = cell
	_path = path
	_deposits = deposits
	_kind = deposits.deposit_at(cell)
	service = path_service


func start() -> bool:
	worker.rock_cell = rock_cell
	_progress = 0.0
	if _path.size() <= 1:
		worker.route = []
		worker.route_changed.emit()
		worker.enter_state(Worker.State.MINING)
		return true
	worker.enter_state(Worker.State.TO_ROCK)
	worker.route = PathSmoother.smooth(_path, service)
	worker.route_changed.emit()
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_ROCK:
		worker.route = []
		worker.enter_state(Worker.State.MINING)


func tick(delta: float) -> void:
	if worker.state != Worker.State.MINING:
		return
	var deposit := _deposits.deposit_at(rock_cell)
	if deposit == null:
		worker.finish_task()   # the stone is gone
		return
	_progress += worker.work_progress(delta)
	if _progress < deposit.mine_time_seconds:
		return
	var amount := mini(deposit.amount, worker.carry_capacity())
	var home := worker.workplace
	if home == null or home.storage.free_space(deposit.yields) < amount:
		_deposits.release(rock_cell)
		worker.finish_task()   # full: give the rock up and wait inside, where it can eat
		return
	_deposits.mine(rock_cell)
	home.storage.reserve_space(deposit.yields, amount)
	worker.carried_resource = deposit.yields
	worker.carried_amount = amount
	worker.gathered.emit(deposit.yields, amount)
	worker.finish_task()   # home (GoToWorkTask), carrying the stone


## With no way to the stone any more it gives the tile up and goes back to work.
func revalidate() -> bool:
	if worker.state == Worker.State.MINING or WorkerWalk.plan_route_next_to(worker, rock_cell, service):
		return true
	_deposits.release(rock_cell)
	worker.finish_task()
	return false


func cancel() -> void:
	if _deposits.reserved_by(rock_cell) == worker:
		_deposits.release(rock_cell)


func label() -> String:
	var verb := _kind.work_label if _kind != null else "Mining"
	var what := _kind.display_name.to_lower() if _kind != null else "stone"
	return verb if worker.state == Worker.State.MINING else "Going to " + what
