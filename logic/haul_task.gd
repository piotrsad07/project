class_name HaulTask
extends WorkerTask
## A HAUL job: TO_PICKUP (walk to the source, take the goods) -> TO_TARGET (walk to the
## target, deliver) -> done.

var job: Job
var _board: JobBoard


func _init(claimed_job: Job, board: JobBoard, path_service: PathfindingService) -> void:
	job = claimed_job
	_board = board
	service = path_service


func start() -> bool:
	worker.job = job
	if not WorkerWalk.plan_route_to(worker, job.source, service):
		_board.release(job)
		worker.job = null
		return false
	worker.enter_state(Worker.State.TO_PICKUP)
	return true


func on_arrived() -> void:
	match worker.state:
		Worker.State.TO_PICKUP:
			_pick_up()
		Worker.State.TO_TARGET:
			_deliver()


## If there is no way to the destination any more, the job goes back to the board (goods
## already picked up go back to the source).
func revalidate() -> bool:
	var target := job.source if worker.state == Worker.State.TO_PICKUP else job.target
	if WorkerWalk.plan_route_to(worker, target, service):
		return true
	worker.drop_task()
	return false


func cancel() -> void:
	if worker.state == Worker.State.TO_TARGET:
		# Put the goods back at the source and promise them to the job again.
		job.source.storage.put_back(worker.carried_resource, worker.carried_amount)
		job.source.storage.reserve_take(worker.carried_resource, worker.carried_amount)
		worker.carried_amount = 0
		worker.carried_resource = null
	_board.release(job)
	worker.job = null


func label() -> String:
	return WorkerText.carrying_text(worker) if worker.state == Worker.State.TO_TARGET else "To pickup"


func destination() -> PlacedBuilding:
	return job.source if worker.state == Worker.State.TO_PICKUP else job.target


func _pick_up() -> void:
	job.source.storage.take_reserved(job.resource, job.amount)
	worker.carried_resource = job.resource
	worker.carried_amount = job.amount
	worker.enter_state(Worker.State.TO_TARGET)
	if not WorkerWalk.plan_route_to(worker, job.target, service):
		worker.drop_task()   # picked up, but no way to the target: set the goods back down


func _deliver() -> void:
	job.target.storage.receive_reserved(job.resource, job.amount)
	_board.complete(job)
	worker.job = null
	worker.carried_amount = 0
	worker.carried_resource = null
	worker.finish_task()
