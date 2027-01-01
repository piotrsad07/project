class_name CarryTask
extends WorkerTask
## Walk to a settler who lies knocked out, then take them home.

var patient: Worker
var _home: Vector2i
var _carrying := false


func _init(who: Worker, home_door: Vector2i, path_service: PathfindingService) -> void:
	patient = who
	_home = home_door
	service = path_service


func start() -> bool:
	return _walk(patient.tile)


func on_arrived() -> void:
	if _carrying:
		_set_down()
	else:
		_pick_up()


func tick(_delta: float) -> void:
	if not patient.is_lying():
		worker.finish_task()
	elif _carrying:
		patient.walker.position = worker.walker.position
		patient.walker.previous_position = worker.walker.previous_position
		patient.tile = worker.tile


func revalidate() -> bool:
	if _walk(_home if _carrying else patient.tile):
		return true
	worker.drop_task()
	return false


func label() -> String:
	return "%s %s" % ["Carrying home" if _carrying else "Going to help", patient.first_name]


func _walk(target: Vector2i) -> bool:
	worker.enter_state(Worker.State.TO_HOME)
	if worker.tile == target:
		on_arrived()
		return true
	return WorkerWalk.plan_route_to_tile(worker, target, service)


func _pick_up() -> void:
	_carrying = true
	if not _walk(_home):
		_set_down()


func _set_down() -> void:
	patient.get_up()
	worker.finish_task()
