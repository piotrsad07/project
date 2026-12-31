class_name ShelterTask
extends WorkerTask
## The bell is ringing: walk home (or to the nearest house or storehouse) and stay inside
## until the all clear.

var raids: RaidSystem
var _place: PlacedBuilding


func _init(raid_system: RaidSystem, path_service: PathfindingService) -> void:
	raids = raid_system
	service = path_service


func start() -> bool:
	_go()
	return true


func on_arrived() -> void:
	_settle()


func tick(_delta: float) -> void:
	if not raids.alarm:
		worker.finish_task()


func revalidate() -> bool:
	if worker.state == Worker.State.TO_HOME or _place != null and not raids.is_standing(_place):
		_go()
	return true


func label() -> String:
	return "Running indoors" if worker.state == Worker.State.TO_HOME else "Taking shelter"


func destination() -> PlacedBuilding:
	return _place


func is_indoors() -> bool:
	return worker.state == Worker.State.AT_HOME and _place != null


func _go() -> void:
	_place = raids.shelter_for(worker)
	if _place != null and worker.tile != _place.entrance_cell() and WorkerWalk.plan_route_to(worker, _place, service):
		worker.enter_state(Worker.State.TO_HOME)
		return
	if _place != null and worker.tile != _place.entrance_cell():
		_place = null   # no way there: stay where one stands
	_settle()


func _settle() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.AT_HOME)
