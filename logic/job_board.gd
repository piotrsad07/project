class_name JobBoard
extends RefCounted
## Where buildings post jobs and idle workers claim them.
## Posting promises the goods at the source and the room at the target, so jobs
## never fight over the same wood or the same free space. Claiming hands a job to
## exactly one worker: the open job with the cheapest walk to its pickup.

## Sent when a new job appears.
signal job_posted(job: Job)

var _jobs: Array[Job] = []
var _next_id: int = 1


## Posts a haul job. Returns it, or null if the source doesn't have that much
## unpromised stock or the target doesn't have that much unpromised room.
func post_haul(source: PlacedBuilding, target: PlacedBuilding, resource: ResourceDef, amount: int) -> Job:
	if source == target or amount <= 0:
		return null
	if not source.storage.reserve_take(resource, amount):
		return null
	if not target.storage.reserve_space(resource, amount):
		source.storage.cancel_reserved_take(resource, amount)
		return null
	var job := Job.new(_next_id, source, target, resource, amount)
	_next_id += 1
	_jobs.append(job)
	job_posted.emit(job)
	return job


## All jobs nobody has claimed, oldest first.
func open_jobs() -> Array[Job]:
	return _jobs.filter(func(job: Job) -> bool: return job.state == Job.State.OPEN)


func claimed_jobs() -> Array[Job]:
	return _jobs.filter(func(job: Job) -> bool: return job.state == Job.State.CLAIMED)


## Gives the claimer the open job whose pickup is cheapest to walk to from `from_tile`.
## Jobs that pick up from a pile of goods come first: any reachable pile job beats every
## other job, however close (piles are only temporary storage). Cheapest walk decides among equals.
## Skips jobs bigger than `max_amount`, jobs whose pickup can't be reached, and
## jobs whose target can't be reached from the pickup. Returns null if none fits.
## A job can only be claimed once: after this it is no longer open.
func claim_nearest(claimer: RefCounted, from_tile: Vector2i, service: PathfindingService,
		max_amount: int) -> Job:
	var best: Job = null
	var best_cost := INF
	var best_is_pile := false
	for job in open_jobs():
		if job.amount > max_amount:
			continue
		var to_pickup := service.find_path_to_building(from_tile, job.source)
		if to_pickup.is_empty():
			continue
		var cost := service.path_cost(to_pickup)
		# Equal cost: the older job (lower id) wins, because open_jobs() is oldest first.
		var is_pile := job.source.type.is_pile
		if is_pile == best_is_pile and cost >= best_cost:
			continue
		if best_is_pile and not is_pile:
			continue
		if service.find_path_to_building(to_pickup[-1], job.target).is_empty():
			continue
		best = job
		best_cost = cost
		best_is_pile = is_pile
	if best != null:
		best.state = Job.State.CLAIMED
		best.claimed_by = claimer
	return best


## Puts a claimed job back on the board for someone else. Its promises stay in place.
func release(job: Job) -> void:
	if job.state == Job.State.CLAIMED:
		job.state = Job.State.OPEN
		job.claimed_by = null


## Marks a claimed job finished and takes it off the board.
func complete(job: Job) -> void:
	if job.state == Job.State.CLAIMED:
		job.state = Job.State.DONE
		job.claimed_by = null
		_jobs.erase(job)


## Removes a job that can no longer be done and gives back both promises
## (the goods at the source and the room at the target).
func cancel(job: Job) -> void:
	if job.state == Job.State.DONE or job.state == Job.State.CANCELLED:
		return
	job.source.storage.cancel_reserved_take(job.resource, job.amount)
	job.target.storage.cancel_reserved_space(job.resource, job.amount)
	job.state = Job.State.CANCELLED
	job.claimed_by = null
	_jobs.erase(job)
