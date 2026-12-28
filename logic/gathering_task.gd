class_name GatheringTask
extends WorkerTask
## Off duty: TO_PASTIME (walk to the door) -> PASTIME (stand with the others) until the
## evening's gathering ends.

var gathering: EveningGathering
var routine: DailyRoutine


func _init(called: EveningGathering, daily_routine: DailyRoutine, path_service: PathfindingService) -> void:
	gathering = called
	routine = daily_routine
	service = path_service


func start() -> bool:
	if worker.tile == gathering.place.entrance_cell():
		_arrive()
		return true
	if not WorkerWalk.plan_route_to(worker, gathering.place, service):
		return false
	worker.enter_state(Worker.State.TO_PASTIME)
	return true


func on_arrived() -> void:
	_arrive()


func tick(_delta: float) -> void:
	if routine.gathering != gathering or routine.phase() != DailyRoutine.Phase.EVENING:
		worker.finish_task()


func revalidate() -> bool:
	if routine.is_standing(gathering.place):
		if worker.state == Worker.State.PASTIME or WorkerWalk.plan_route_to(worker, gathering.place, service):
			return true
	if routine.gathering == gathering:
		routine.gathering = null
	worker.finish_task()
	return false


func label() -> String:
	if worker.state != Worker.State.PASTIME:
		return gathering.going_label
	return gathering.leader_label if worker.settler_id == gathering.leader_id else gathering.label


func destination() -> PlacedBuilding:
	return gathering.place


func _arrive() -> void:
	worker.route = []
	worker.route_changed.emit()
	worker.enter_state(Worker.State.PASTIME)
	if gathering.on_arrival.is_valid():
		gathering.on_arrival.call(worker)
