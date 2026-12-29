class_name FieldWorkTask
extends WorkerTask
## Shared part of the three farm tasks (plowing, planting, harvesting). The farmer has claimed
## one field tile: TO_FIELD (walk onto the tile) -> working for a while -> the field changes ->
## it goes on to the next free tile of the same farm that needs the same work (still claiming
## it), or goes home. A subclass says which state it works in, how long, and what it does.

## The field tile being worked on.
var cell: Vector2i

var _path: Array[Vector2i]
var _farm: FarmWork
var _context: WorkplaceSystem
var _fields: FieldService
## Seconds spent working on this tile so far.
var _progress: float = 0.0


## `path` leads onto the tile (from FieldService.find_nearest).
func _init(field_cell: Vector2i, path: Array[Vector2i], farm: FarmWork, context: WorkplaceSystem) -> void:
	cell = field_cell
	_path = path
	_farm = farm
	_context = context
	_fields = context.state.fields
	service = context.service


# --- what a subclass says ---------------------------------------------------

## The worker state while working on the tile.
func work_state() -> Worker.State:
	return Worker.State.IDLE


## The crop state the tile must be in for this work.
func wanted_state() -> FieldService.CropState:
	return FieldService.CropState.UNPLOWED


## Seconds the work takes.
func work_time() -> float:
	return 1.0


## True if this kind of work may go on in the current season.
func season_allows() -> bool:
	return true


## The work is done: change the field (and what the worker carries).
func complete() -> void:
	pass


## True if the work can be finished now (harvesting needs room at the farmhouse).
func can_complete() -> bool:
	return true


## True if the worker may go on to another tile after this one.
func can_chain() -> bool:
	return season_allows()


## True if `next_cell` may be the next tile (it already is in the wanted state).
func accepts_next(_next_cell: Vector2i) -> bool:
	return true


func work_label() -> String:
	return "Working"


# --- the task ---------------------------------------------------------------

func start() -> bool:
	_progress = 0.0
	if _path.size() <= 1:
		worker.route = []
		worker.route_changed.emit()
		_begin_work()
		return true
	worker.enter_state(Worker.State.TO_FIELD)
	worker.route = PathSmoother.smooth(_path, service)
	worker.route_changed.emit()
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_FIELD:
		worker.route = []
		_begin_work()


func tick(delta: float) -> void:
	if worker.state != work_state():
		return
	if not _tile_still_fits():
		_give_up()
		return
	_progress += worker.work_progress(delta)
	if _progress < work_time():
		return
	if not can_complete():
		_give_up()   # e.g. the farmhouse is full: take the load home, eat or sleep, come back
		return
	complete()
	_fields.release(cell)
	_go_on()


## With no way onto the tile any more it gives the tile up and goes back to work.
func revalidate() -> bool:
	if worker.state == work_state():
		return true
	if not _tile_still_fits():
		_give_up()
		return false
	var path := service.find_path(worker.tile, cell)
	if path.is_empty():
		_give_up()
		return false
	worker.route = PathSmoother.smooth(path, service)
	worker.route_changed.emit()
	return true


func cancel() -> void:
	if _fields.reserved_by(cell) == worker:
		_fields.release(cell)


func label() -> String:
	return work_label() if worker.state == work_state() else "Going to field"


# --- helpers ----------------------------------------------------------------

func _begin_work() -> void:
	worker.enter_state(work_state())


func _tile_still_fits() -> bool:
	return _fields.is_field(cell) and _fields.crop_state(cell) == wanted_state() and not _is_rested()


## A resting farm's farmers still harvest, but no longer plow or sow.
func _is_rested() -> bool:
	return wanted_state() < FieldService.CropState.RIPE and worker.workplace != null \
			and worker.workplace.fields_resting


func _give_up() -> void:
	cancel()
	worker.finish_task()


## The tile is done: on to the next free tile that needs the same work, or home.
func _go_on() -> void:
	if worker.try_start_meal():
		return   # hungry: eat before the next tile
	var building := worker.workplace
	# Harvesting goes on at a production limit; nothing goes on while paused.
	var stopped := building.work_paused or (wanted_state() < FieldService.CropState.RIPE
			and _context.state.orders.is_stopped(building))
	var off_duty := worker.routine != null and worker.routine.is_off_duty(worker)
	if can_chain() and not stopped and not _is_rested() and not off_duty:
		var found := _fields.find_nearest(building, worker.tile, wanted_state(), service, accepts_next)
		if not found.is_empty():
			var next_cell: Vector2i = found["cell"]
			var next_path: Array[Vector2i] = found["path"]
			_fields.reserve(next_cell, worker)
			worker.finish_task(_make_next(next_cell, next_path))
			return
	worker.finish_task()


## A task of the same kind for the next tile.
func _make_next(next_cell: Vector2i, next_path: Array[Vector2i]) -> WorkerTask:
	return get_script().new(next_cell, next_path, _farm, _context)
