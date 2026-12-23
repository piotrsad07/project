class_name JobBoard
extends RefCounted
## Where buildings post jobs and idle workers claim them.
## Posting a job is only a request: it promises nothing, so goods stay counted and spendable.
## Claiming hands a job to exactly one worker (the open job with the cheapest walk to its pickup),
## and only then are the goods at the source and the room at the target promised to it, so two
## workers never fight over the same wood or the same free space.

## Sent when a new job appears.
signal job_posted(job: Job)

## Slack for rounding when a straight-line guess is compared with a route's cost.
const COST_MARGIN := 0.001

## Set by WorkerSystem: false for a site that already has all the builders it may have.
var build_open: Callable
## Optional func(job: Job) -> int: the most this haul job may take right now (the player's
## kept-back goods). HaulPlanner sets it.
var take_limit: Callable = Callable()

var _jobs: Array[Job] = []
var _next_id: int = 1


## Posts a haul request. Returns it, or null if the source doesn't have that much stock
## that is neither promised nor already asked for by another open job, or the target
## doesn't have that much room left in the same sense. Nothing is promised yet.
func post_haul(source: PlacedBuilding, target: PlacedBuilding, resource: ResourceDef, amount: int) -> Job:
	if source == target or amount <= 0:
		return null
	if amount > unrequested_goods(source, resource) or amount > unrequested_room(target, resource):
		return null
	var job := Job.new(_next_id, source, target, resource, amount)
	_next_id += 1
	_jobs.append(job)
	job_posted.emit(job)
	return job


## Posts a trip that takes a switched-off good from one storehouse to another. Unlike
## post_haul it also leaves alone goods and room that other moving-out trips asked for.
## Returns null if there isn't that much.
func post_move_out(source: PlacedBuilding, target: PlacedBuilding, resource: ResourceDef, amount: int) -> Job:
	if amount > goods_to_move_out(source, resource) or amount > room_to_move_into(target, resource):
		return null
	var job := post_haul(source, target, resource, amount)
	if job != null:
		job.moves_out = true
	return job


## Goods at a storehouse that no job of any kind has asked for.
func goods_to_move_out(source: PlacedBuilding, resource: ResourceDef) -> int:
	return source.storage.available_to_take(resource) - _asked(source, resource, true, true)


## Room at a storehouse that no job of any kind has asked for.
func room_to_move_into(target: PlacedBuilding, resource: ResourceDef) -> int:
	return target.storage.free_space(resource) - _asked(target, resource, false, true)


## Posts a BUILD job for a construction site whose materials are all in. Returns null if
## the building is not a site.
func post_build(site: PlacedBuilding) -> Job:
	if site == null or not site.is_under_construction():
		return null
	var job := Job.new(_next_id, site, site, null, 0)
	job.type = Job.Type.BUILD
	_next_id += 1
	_jobs.append(job)
	job_posted.emit(job)
	return job


## Goods at the source that are free (not promised) and not yet asked for by an open job.
## Moving-out trips don't count, so they never keep goods away from a site or a workshop.
func unrequested_goods(source: PlacedBuilding, resource: ResourceDef) -> int:
	return source.storage.available_to_take(resource) - _asked(source, resource, true, false)


## Room at the target that is free (not promised) and not yet asked for by an open job
## (moving-out trips don't count).
func unrequested_room(target: PlacedBuilding, resource: ResourceDef) -> int:
	return target.storage.free_space(resource) - _asked(target, resource, false, false)


## How much open jobs ask to take from (or bring to) this building.
func _asked(building: PlacedBuilding, resource: ResourceDef, as_source: bool, with_move_outs: bool) -> int:
	var asked := 0
	for job in open_jobs():
		if job.resource == resource and (job.source if as_source else job.target) == building \
				and (with_move_outs or not job.moves_out):
			asked += job.amount
	return asked


## Throws away open requests that can't be done any more because the goods were used up
## (spent on a building, say) or the room is gone. Nothing was promised, so nothing to give back.
func prune_stale_requests() -> void:
	for job in open_jobs():
		if job.type == Job.Type.BUILD:
			continue
		if job.source.storage.available_to_take(job.resource) <= 0 or job.target.storage.free_space(job.resource) <= 0 \
				or _limit_of(job) <= 0:
			cancel(job)


## All jobs nobody has claimed, oldest first.
func open_jobs() -> Array[Job]:
	return _jobs.filter(func(job: Job) -> bool: return job.state == Job.State.OPEN)


func claimed_jobs() -> Array[Job]:
	return _jobs.filter(func(job: Job) -> bool: return job.state == Job.State.CLAIMED)


## Gives the claimer the open job whose pickup is cheapest to walk to from `from_tile`.
## Jobs for the site the player wants first beat everything else. After those,
## jobs that pick up from a pile of goods come first: any reachable pile job beats every
## other job, however close (piles are only temporary storage). Trips that move a
## switched-off good out of a storehouse come last. Cheapest walk decides among equals.
## Skips jobs bigger than `max_amount`, jobs whose pickup can't be reached, and
## jobs whose target can't be reached from the pickup (and BUILD jobs if `include_build` is
## false, HAUL jobs if `include_haul` is false). A claimer that can carry more tops the job up from matching jobs (see _top_up).
## Returns null if none fits.
## A job can only be claimed once: after this it is no longer open.
func claim_nearest(claimer: RefCounted, from_tile: Vector2i, service: PathfindingService,
		max_amount: int, include_build: bool = true, include_haul: bool = true) -> Job:
	var best := _best_job(from_tile, service, max_amount, include_build, include_haul)
	if best != null and best.type == Job.Type.BUILD:
		best.state = Job.State.CLAIMED   # building work promises no goods or room
		best.claimed_by = claimer
	elif best != null:
		# Now the promises are made. The job shrinks if some of the goods have been used up.
		best.amount = _claimable_amount(best)
		best.source.storage.reserve_take(best.resource, best.amount)
		best.target.storage.reserve_space(best.resource, best.amount)
		best.reserved = true
		best.state = Job.State.CLAIMED
		best.claimed_by = claimer
		_top_up(best, max_amount)
	return best


## The job claim_nearest should give, or null. Jobs are tried best rank first and then by how
## near their pickup is, so the search can stop once even a straight walk to the next pickup
## would cost more than the best route found.
func _best_job(from_tile: Vector2i, service: PathfindingService, max_amount: int,
		include_build: bool, include_haul: bool) -> Job:
	var candidates: Array[Vector3] = []   # x = -rank, y = cheapest possible walk, z = place in the list
	var open := open_jobs()
	var weight := service.min_weight()
	for i in open.size():
		var job := open[i]
		if job.amount > max_amount:
			continue
		if job.type == Job.Type.BUILD and (not include_build
				or (build_open.is_valid() and not build_open.call(job.target))):
			continue
		if job.type == Job.Type.HAUL and not include_haul:
			continue
		if _claimable_amount(job) <= 0:
			continue   # the goods were used up or the room is gone: not worth a walk
		var straight := Vector2(job.source.entrance_cell() - from_tile).length() * weight
		candidates.append(Vector3(-_rank(job), straight, i))
	candidates.sort()
	var best: Job = null
	var best_cost := INF
	var best_place := 0
	var best_rank := 0
	var walks: Dictionary = {}   # pickup -> route to it, so each is searched once
	for candidate in candidates:
		var job := open[int(candidate.z)]
		var rank := -int(candidate.x)
		if best != null and (rank < best_rank or candidate.y > best_cost + COST_MARGIN):
			break
		if not walks.has(job.source):
			walks[job.source] = service.find_path_to_building(from_tile, job.source)
		var to_pickup: Array[Vector2i] = walks[job.source]
		if to_pickup.is_empty():
			continue
		var cost := service.path_cost(to_pickup)
		# Equal cost: the older job wins (open_jobs() is oldest first).
		if best != null and (cost > best_cost or (cost == best_cost and int(candidate.z) > best_place)):
			continue
		if service.find_path_to_building(to_pickup[-1], job.target).is_empty():
			continue
		best = job
		best_cost = cost
		best_place = int(candidate.z)
		best_rank = rank
	return best


## Higher ranks are claimed first, whatever the walk.
static func _rank(job: Job) -> int:
	if job.target.is_first_in_line():
		return 2
	if job.moves_out:
		return -1
	return 1 if job.source.type.is_pile else 0


## A claimer that carries more than one load (a cart) also takes the same goods from other open
## jobs with the same pickup and target, up to `max_amount`. Their goods and room are promised
## to the claimed job; a job left with nothing is removed.
func _top_up(job: Job, max_amount: int) -> void:
	for other in open_jobs():
		var room := max_amount - job.amount
		if room <= 0:
			return
		if other.type != Job.Type.HAUL or other.source != job.source or other.target != job.target or other.resource != job.resource:
			continue
		var extra := mini(room, mini(other.amount, mini(job.source.storage.available_to_take(job.resource),
				job.target.storage.free_space(job.resource))))
		extra = mini(extra, _limit_of(other))
		if extra <= 0:
			continue
		job.source.storage.reserve_take(job.resource, extra)
		job.target.storage.reserve_space(job.resource, extra)
		job.amount += extra
		other.amount -= extra
		if other.amount <= 0:
			cancel(other)


## How much of the job can be promised right now (0 if nothing).
func _claimable_amount(job: Job) -> int:
	if job.type == Job.Type.BUILD:
		var site := job.target.construction
		return 1 if site != null and site.has_all_materials() else 0
	return mini(mini(job.amount, _limit_of(job)), mini(job.source.storage.available_to_take(job.resource),
			job.target.storage.free_space(job.resource)))


func _limit_of(job: Job) -> int:
	return take_limit.call(job) if take_limit.is_valid() else job.amount


## Puts a claimed job back on the board as an open request for someone else. The promises
## are given back (the goods become spendable again) until the next worker claims it.
func release(job: Job) -> void:
	if job.state == Job.State.CLAIMED:
		_give_back_promises(job)
		job.state = Job.State.OPEN
		job.claimed_by = null


## Marks a claimed job finished and takes it off the board.
func complete(job: Job) -> void:
	if job.state == Job.State.CLAIMED:
		job.state = Job.State.DONE
		job.claimed_by = null
		_jobs.erase(job)


## Removes a job that can no longer be done and gives back its promises, if it had any
## (the goods at the source and the room at the target).
func cancel(job: Job) -> void:
	if job.state == Job.State.DONE or job.state == Job.State.CANCELLED:
		return
	_give_back_promises(job)
	job.state = Job.State.CANCELLED
	job.claimed_by = null
	_jobs.erase(job)


func _give_back_promises(job: Job) -> void:
	if not job.reserved:
		return
	job.source.storage.cancel_reserved_take(job.resource, job.amount)
	job.target.storage.cancel_reserved_space(job.resource, job.amount)
	job.reserved = false
