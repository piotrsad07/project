class_name BuildTask
extends WorkerTask
## A BUILD job: TO_PICKUP (walk to the construction site) -> WORKING (WorkerSystem adds
## building progress each frame) -> done when the site is finished (finish()).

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
	if worker.state == Worker.State.TO_PICKUP:
		worker.route = []
		worker.enter_state(Worker.State.WORKING)


## A builder already at its site stays; one on the way plans again or gives the job back.
func revalidate() -> bool:
	if worker.state == Worker.State.WORKING:
		return true
	if WorkerWalk.plan_route_to(worker, job.source, service):
		return true
	worker.drop_task()
	return false


## The site is finished: the job is done.
func finish() -> void:
	_board.complete(job)
	worker.job = null
	worker.finish_task()


func cancel() -> void:
	_board.release(job)
	worker.job = null


func label() -> String:
	return "Building" if worker.state == Worker.State.WORKING else "To pickup"


func destination() -> PlacedBuilding:
	return job.target if worker.state == Worker.State.WORKING else job.source
