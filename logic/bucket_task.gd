class_name BucketTask
extends WorkerTask
## Carry water to a fire, over and over, until it is out or the building is gone:
## TO_WATER -> FILLING (at a well or lake) -> TO_FIRE -> DOUSING -> TO_WATER ...

## The burning building.
var target: PlacedBuilding
var fire: FireSystem

var _spot: Vector2i
var _timer: float = 0.0


func _init(building: PlacedBuilding, fire_system: FireSystem, path_service: PathfindingService) -> void:
	target = building
	fire = fire_system
	service = path_service


func start() -> bool:
	return _go_for_water()


func on_arrived() -> void:
	_timer = 0.0
	if worker.state == Worker.State.TO_WATER:
		_stand(Worker.State.FILLING_BUCKET)
	elif worker.state == Worker.State.TO_FIRE:
		_stand(Worker.State.DOUSING)


func tick(delta: float) -> void:
	if not target.is_burning():
		worker.finish_task()
		return
	if worker.state == Worker.State.FILLING_BUCKET:
		_timer += delta
		if _timer >= fire.def().fill_seconds and not _go_to_fire():
			worker.finish_task()
	elif worker.state == Worker.State.DOUSING:
		_timer += delta
		if _timer < fire.def().throw_seconds:
			return
		fire.douse(target)
		if not target.is_burning():
			worker.finish_task()
		elif worker.try_start_meal():
			return   # hungry: eat between two buckets (FireSystem calls them back later)
		elif worker.task == self and not _go_for_water():
			worker.finish_task()


func revalidate() -> bool:
	var fine := target.is_burning()
	if fine and worker.state == Worker.State.TO_WATER:
		fine = _go_for_water()
	elif fine and worker.state == Worker.State.TO_FIRE:
		fine = _go_to_fire()
	if not fine:
		worker.finish_task()
	return fine


func label() -> String:
	match worker.state:
		Worker.State.TO_WATER:
			return "Running for water"
		Worker.State.FILLING_BUCKET:
			return "Filling a bucket"
		Worker.State.TO_FIRE:
			return "Carrying water"
	return "Fighting the fire"


func destination() -> PlacedBuilding:
	return target if worker.state == Worker.State.DOUSING else null


func _go_for_water() -> bool:
	var spot: Variant = fire.water_spot(target)
	return spot != null and _walk(spot, Worker.State.TO_WATER)


func _go_to_fire() -> bool:
	var spot: Variant = fire.stand_tile(target, worker.tile)
	return spot != null and _walk(spot, Worker.State.TO_FIRE)


func _walk(spot: Vector2i, state: Worker.State) -> bool:
	_spot = spot
	if worker.tile != spot and not WorkerWalk.plan_route_to_tile(worker, spot, service):
		return false
	worker.enter_state(state)
	if worker.tile == spot:
		worker.route = []
		worker.route_changed.emit()
		on_arrived()
	return true


func _stand(state: Worker.State) -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(state)
