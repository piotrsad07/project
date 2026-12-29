class_name HomeTask
extends WorkerTask
## Off duty: TO_HOME (walk to the house) -> AT_HOME (the evening, then asleep) until work
## starts again. A homeless settler waits beside a storehouse or pile instead, outdoors.

var routine: DailyRoutine
var _place: PlacedBuilding
var _phase: DailyRoutine.Phase


func _init(daily_routine: DailyRoutine, path_service: PathfindingService) -> void:
	routine = daily_routine
	service = path_service


func start() -> bool:
	_phase = routine.phase(worker)
	_go()
	return true


func on_arrived() -> void:
	_settle()


func tick(_delta: float) -> void:
	# A day of rest starts at home: get up for a pastime.
	var getting_up := routine.rest_day and routine.phase(worker) == DailyRoutine.Phase.WORK and _phase != routine.phase(worker)
	if not routine.is_off_duty(worker) or getting_up:
		worker.finish_task()


## The house was demolished, the way changed or the settler moved house: pick a place again.
func revalidate() -> bool:
	var gone := _place != null and not routine.is_standing(_place)
	var moved := worker.home != null and _place != worker.home
	if gone or moved or worker.state == Worker.State.TO_HOME:
		_go()
	return true


func label() -> String:
	if worker.state == Worker.State.TO_HOME:
		return "Going home" if worker.home != null else "Going to sleep"
	if routine.phase(worker) == DailyRoutine.Phase.NIGHT:
		return "Sleeping" if worker.home != null else "Sleeping rough"
	return "At home" if worker.home != null else "Resting outside"


func destination() -> PlacedBuilding:
	return _place


func is_indoors() -> bool:
	return worker.state == Worker.State.AT_HOME and _place != null and _place == worker.home


func _go() -> void:
	_place = routine.sleeping_place(worker)
	if _place != null and worker.tile != _place.entrance_cell() and WorkerWalk.plan_route_to(worker, _place, service):
		worker.enter_state(Worker.State.TO_HOME)
		return
	if _place != null and worker.tile != _place.entrance_cell():
		_place = null   # no way there: sleep where one stands
	_settle()


func _settle() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.AT_HOME)
