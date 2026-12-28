class_name HaulPlanner
extends RefCounted
## Decides which goods have to be carried where: posts haul and BUILD jobs on the job board and
## calls them off again when they no longer make sense. WorkerSystem owns it. No nodes.

var board: JobBoard

var _state: GameState
var _service: PathfindingService
var _system: WorkerSystem
## Goods short of a full load: [building, resource] -> [amount, the hour it was first seen].
var _waiting: Dictionary = {}


func _init(state: GameState, service: PathfindingService, system: WorkerSystem) -> void:
	_state = state
	_service = service
	_system = system
	board = system.board
	board.take_limit = _take_limit


## Posts haul jobs: a full load for every `job_size` of goods a producing building has waiting,
## and loads (the last one possibly smaller) for everything inside a pile on the ground.
## The goods go to the warehouse that is cheapest to WALK to (not just nearest on the map),
## skipping warehouses that can't be reached. When a warehouse is full the next one is tried.
## Construction sites ask for their missing materials, and for a builder once all are in.
func plan_jobs() -> void:
	_update_stop_reasons()
	_trim_to_spare()
	for source in _buildings_first_in_line_first():
		if source.herd != null and not source.is_under_construction():
			_request_feed(source)
		if source.is_under_construction():
			_plan_site(source)
		elif source.is_owned_pile():
			continue   # a woodcutter's log pile: only its woodcutter takes from it
		elif source.type.is_pile:
			_post_pile_hauls(source)
		elif source.type.output != null:
			_post_hauls(source, source.type.output)
			for extra in source.type.extra_outputs + source.type.side_goods:
				_post_hauls(source, extra)
			_request_inputs(source)
		elif source.is_warehouse():
			_post_move_outs(source)


## Writes "Paused" or "Limit reached" on stopped workplaces (and clears it again).
func _update_stop_reasons() -> void:
	for building in _state.buildings:
		if not building.is_under_construction():
			building.set_stop_reason(_state.orders.stop_reason(building))
			# A stopped workshop's deliveries not yet picked up are called off.
			if building.stop_reason != "" and building.type.production != null:
				drop_deliveries(func(job: Job) -> bool: return job.target == building)


## All buildings, with the site the player wants first moved to the front, so it asks for
## goods before anyone else.
func _buildings_first_in_line_first() -> Array[PlacedBuilding]:
	var result := _state.buildings.duplicate()
	for i in result.size():
		if result[i].is_first_in_line():
			result.push_front(result.pop_at(i))
			break
	return result


## Trips that take switched-off goods from this storehouse to others that accept them,
## cheapest walk first.
func _post_move_outs(source: PlacedBuilding) -> void:
	for resource in source.storage.refused():
		if board.goods_to_move_out(source, resource) <= 0:
			continue
		for store in _stores_by_walking_cost(source, resource, 1):
			while true:
				var amount := mini(_system.job_size, mini(board.goods_to_move_out(source, resource),
						board.room_to_move_into(store, resource)))
				if amount <= 0 or board.post_move_out(source, store, resource, amount) == null:
					break


## Cancels the matching haul jobs, unless the goods are already being carried.
func drop_deliveries(matches: Callable) -> void:
	for job in board.open_jobs() + board.claimed_jobs():
		if job.type != Job.Type.HAUL or not matches.call(job):
			continue
		var carrier := job.claimed_by as Worker
		if carrier != null:
			if carrier.state != Worker.State.TO_PICKUP:
				continue
			if carrier.workplace != null:
				carrier.begin(GoToWorkTask.new(_service))   # a storehouse hauler walks back
			else:
				carrier.drop_task()
		board.cancel(job)


## A construction site: haul jobs for each missing material (from the warehouses and piles
## cheapest to walk from, up to `job_size` per load), or one BUILD job when everything is in.
func _plan_site(site: PlacedBuilding) -> void:
	if not site.can_be_worked_on():
		return
	var construction := site.construction
	if construction.has_all_materials():
		var job := construction.build_job
		if job == null or job.state == Job.State.CANCELLED or job.state == Job.State.DONE:
			construction.build_job = board.post_build(site)
		if construction.build_first:
			_system.sites.call_builders_to(site)
		return
	for resource in construction.cost():
		_request_goods(site, resource)


## A staffed building with recipe inputs (sawmill) asks for them like a site asks for materials.
## Nobody assigned = nothing is brought, so an empty workshop hoards no goods.
func _request_inputs(building: PlacedBuilding) -> void:
	var production := building.type.production
	if production == null or _state.assigned_workers(building).is_empty() \
			or _state.orders.is_stopped(building):
		return
	for resource in production.inputs:
		for accepted in [resource] + resource.substitutes:
			_request_goods(building, accepted)
	for dish in Dishes.known(_state, building):
		_request_goods(building, dish.ingredient)


## A pen with a herder asks for feed, the way a workshop asks for its inputs.
func _request_feed(pen: PlacedBuilding) -> void:
	_system.herds.update_status(pen)
	var feed := pen.herd.type.feed
	var looked_after := pen.herd.type.product == null or not _state.assigned_workers(pen).is_empty()
	if feed != null and pen.herd.count > 0 and looked_after:
		_request_goods(pen, feed)


## Haul jobs bringing `resource` to `target` from the warehouses and piles cheapest to walk from,
## up to `job_size` per load, until its free room is asked for.
func _request_goods(target: PlacedBuilding, resource: ResourceDef) -> void:
	for source in _sources_by_walking_cost(target, resource):
		while true:
			var amount := mini(_system.job_size, mini(board.unrequested_room(target, resource),
					board.unrequested_goods(source, resource)))
			amount = mini(amount, _unasked_spare(target, resource))
			if amount <= 0 or board.post_haul(source, target, resource, amount) == null:
				break
		if board.unrequested_room(target, resource) <= 0:
			break


## How much of a resource a worker may carry to `job`'s target right now: a workshop never gets
## what the player keeps back. Everything else is not limited.
func _take_limit(job: Job) -> int:
	if not _keeps_back(job.target, job.resource):
		return job.amount
	return _state.reserves.spare(_state.stockpile, job.resource)


## Like _take_limit, for posting: also counts out what open workshop requests already ask for.
func _unasked_spare(target: PlacedBuilding, resource: ResourceDef) -> int:
	if not _keeps_back(target, resource):
		return _system.job_size
	var spare := _state.reserves.spare(_state.stockpile, resource)
	for job in board.open_jobs():
		if job.resource == resource and _keeps_back(job.target, resource):
			spare -= job.amount
	return maxi(spare, 0)


## Shrinks (or drops) open workshop requests that ask for more than is spare now, so they don't
## keep goods away from sites and pens.
func _trim_to_spare() -> void:
	var left: Dictionary[ResourceDef, int] = {}
	for job in board.open_jobs():
		if job.type != Job.Type.HAUL or not _keeps_back(job.target, job.resource):
			continue
		if not left.has(job.resource):
			left[job.resource] = _state.reserves.spare(_state.stockpile, job.resource)
		job.amount = mini(job.amount, left[job.resource])
		left[job.resource] -= job.amount
		if job.amount <= 0:
			board.cancel(job)


## True for a delivery of a recipe input to a finished workshop, when some of that good is kept back.
func _keeps_back(target: PlacedBuilding, resource: ResourceDef) -> bool:
	if _state.reserves.of(resource) <= 0 or target.is_under_construction():
		return false
	var production := target.type.production
	return production != null and not production.inputs.is_empty() and target.herd == null


## Piles and finished warehouses that have this resource unrequested, cheapest walk to the
## site first. Ones that can't reach the site are left out.
func _sources_by_walking_cost(site: PlacedBuilding, resource: ResourceDef) -> Array[PlacedBuilding]:
	var ranked: Array[Array] = []
	for candidate in _state.buildings:
		if candidate.is_owned_pile() or (not candidate.type.is_pile and not candidate.is_warehouse()):
			continue
		if board.unrequested_goods(candidate, resource) <= 0:
			continue
		var cost := _service.building_route_cost(candidate, site)
		if cost >= 0.0:
			ranked.append([cost, candidate])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as float) < (b[0] as float))
	var result: Array[PlacedBuilding] = []
	for entry in ranked:
		result.append(entry[1])
	return result


## Posts haul jobs only for piles of goods (used when a new warehouse appears).
func plan_pile_jobs() -> void:
	board.prune_stale_requests()
	for source in _state.buildings:
		if source.type.is_pile and not source.is_owned_pile():
			_post_pile_hauls(source)


func _post_pile_hauls(pile: PlacedBuilding) -> void:
	for resource in pile.storage.resources_inside():
		_post_hauls(pile, resource)


## A pile with nothing left in it disappears, but only when no job still starts or ends
## there (a worker may still be on the way with the last load).
func remove_finished_piles() -> void:
	for building in _state.buildings.duplicate():
		if building.type.is_pile and not building.is_owned_pile() and building.storage.is_empty() and not _has_job_at(building):
			_state.remove_building(building)


func _has_job_at(building: PlacedBuilding) -> bool:
	for job in board.open_jobs() + board.claimed_jobs():
		if job.source == building or job.target == building:
			return true
	return false


func _post_hauls(source: PlacedBuilding, resource: ResourceDef) -> void:
	var first_load := _load_size(source, resource)
	if first_load <= 0:
		return
	for store in _stores_by_walking_cost(source, resource, first_load):
		while true:
			var amount := _load_size(source, resource)
			if amount <= 0 or board.unrequested_room(store, resource) < amount:
				break
			if board.post_haul(source, store, resource, amount) == null:
				break
		if _load_size(source, resource) <= 0:
			return


## How much to carry in the next job from this building: a full `job_size` from a producer
## (or the rest, once it has not grown for `GameRulesDef.part_load_after_hours`), or whatever
## is left, up to `job_size`, from a pile.
func _load_size(source: PlacedBuilding, resource: ResourceDef) -> int:
	var available := board.unrequested_goods(source, resource)
	if source.type.is_pile:
		return mini(available, _system.job_size)
	var full := source.type.haul_load if source.type.haul_load > 0 else _system.job_size
	if available >= full:
		return full
	return available if available > 0 and _has_waited(source, resource) else 0


## True once this good has lain unchanged in the building for long enough: nothing more is
## coming (another crop, paused, resting), so it is fetched as it is.
func _has_waited(source: PlacedBuilding, resource: ResourceDef) -> bool:
	var key := [source, resource]
	var amount := source.storage.get_amount(resource)
	var seen: Array = _waiting.get(key, [])
	if seen.is_empty() or seen[0] != amount:
		_waiting[key] = [amount, _state.clock.total_hours]
		return false
	return _state.clock.total_hours - (seen[1] as float) >= _state.rules.part_load_after_hours


## Warehouses that can take `amount` of the resource, cheapest walk from the source first.
## Warehouses nobody can walk to are left out. Only warehouses take deliveries: piles and
## producers never do.
func _stores_by_walking_cost(source: PlacedBuilding, resource: ResourceDef, amount: int) -> Array[PlacedBuilding]:
	var ranked: Array[Array] = []
	for candidate in _state.buildings:
		if candidate == source or not candidate.is_warehouse():
			continue
		if board.unrequested_room(candidate, resource) < amount:
			continue
		var cost := _service.building_route_cost(source, candidate)
		if cost >= 0.0:
			ranked.append([cost, candidate])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as float) < (b[0] as float))
	var result: Array[PlacedBuilding] = []
	for entry in ranked:
		result.append(entry[1])
	return result


func cancel_jobs_with_unreachable_targets() -> void:
	var jobs: Array[Job] = board.open_jobs() + board.claimed_jobs()
	for job in jobs:
		if job.type == Job.Type.BUILD:
			continue   # a builder's walk is checked by Worker.revalidate; the site just waits
		# A pickup whose entrance is blocked or boxed in is not the target's fault: that job just waits (it stays open).
		if not _service.is_entrance_open(job.source) or _service.is_boxed_in(job.source.entrance_cell()):
			continue
		if _service.building_route_cost(job.source, job.target) >= 0.0:
			continue
		var worker := job.claimed_by as Worker
		if worker != null:
			worker.release_job(board)
		board.cancel(job)


## Cancels every job that picks up from or delivers to this building. A worker on such a
## job lets go of it first (goods being carried go back to the pickup building), and the
## promises made on the other building are given back.
func cancel_jobs_of(building: PlacedBuilding) -> void:
	var jobs: Array[Job] = board.open_jobs() + board.claimed_jobs()
	for job in jobs:
		if job.source != building and job.target != building:
			continue
		var worker := job.claimed_by as Worker
		if worker != null:
			worker.release_job(board)
		board.cancel(job)
