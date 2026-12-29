class_name PastimeTask
extends WorkerTask
## Off duty: TO_PASTIME (walk to the spot) -> PASTIME (carve, garden or fish for fun) until the
## evening or the working day of a day of rest ends. Makes no goods. A bath is one of these too, and
## so is the night watch, which lasts until work starts.

enum Kind { CARVE, GARDEN, FISH, BATHE, WATCH }

var kind: Kind
var spot: Vector2i
var routine: DailyRoutine
var _phase: DailyRoutine.Phase


func _init(pastime: Kind, at: Vector2i, daily_routine: DailyRoutine, path_service: PathfindingService) -> void:
	kind = pastime
	spot = at
	routine = daily_routine
	service = path_service


func start() -> bool:
	_phase = routine.phase(worker)
	if worker.tile == spot:
		_arrive()
		return true
	if not WorkerWalk.plan_route_to_tile(worker, spot, service):
		return false
	worker.enter_state(Worker.State.TO_PASTIME)
	return true


func on_arrived() -> void:
	_arrive()


func tick(_delta: float) -> void:
	if (kind != Kind.WATCH and routine.phase(worker) != _phase) or not routine.is_off_duty(worker) \
			or (kind == Kind.WATCH and routine.phase(worker) == DailyRoutine.Phase.WORK):
		worker.finish_task()


func revalidate() -> bool:
	if worker.state == Worker.State.PASTIME or WorkerWalk.plan_route_to_tile(worker, spot, service):
		return true
	worker.finish_task()
	return false


func label() -> String:
	var walking := worker.state != Worker.State.PASTIME
	match kind:
		Kind.CARVE:
			return "Going home to carve" if walking else "Carving by the door"
		Kind.GARDEN:
			var garden := routine.free_time.state().garden_of(worker.home)
			var what := "flowers" if garden.get("style", FreeTimeState.FLOWERS) == FreeTimeState.FLOWERS else "the garden"
			return "Going to tend %s" % what if walking else "Tending %s" % what
		Kind.BATHE:
			return "Going to bathe" if walking else "In a hot bath"
		Kind.WATCH:
			return "Going to keep watch" if walking else "Keeping the night watch"
	return "Going fishing for fun" if walking else "Fishing for fun"


func _arrive() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.PASTIME)
	routine.free_time.on_pastime(worker, kind)
