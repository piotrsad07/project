class_name WorkerSystem
extends RefCounted
## Runs the work side of the game: producing goods, posting jobs, spawning workers
## from houses and keeping them busy. Call tick() every frame with the time passed.
## Create the PathfindingService BEFORE this, so it has already updated its tiles when
## a building or road is placed and this class reacts to it.

## Sent when a house has spawned a worker.
signal worker_spawned(worker: Worker)

## Where footsteps are counted (optional). Set it after creating both systems.
var wear: PathWearSystem = null

## Seconds between looking for goods to haul.
const PLAN_INTERVAL := 1.0
## Seconds between idle workers looking for a job.
const CLAIM_INTERVAL := 0.5

## Goods per haul job. Workers that can't carry this much won't claim it.
var job_size: int = 10
var board: JobBoard = JobBoard.new()
var workers: Array[Worker] = []

var _state: GameState
var _service: PathfindingService
var _production_timers: Dictionary[PlacedBuilding, float] = {}
var _plan_timer: float = 0.0
var _claim_timer: float = 0.0


func _init(state: GameState, service: PathfindingService) -> void:
	_state = state
	_service = service
	state.building_placed.connect(_on_building_placed)
	state.road_placed.connect(_on_road_placed)
	state.building_removed.connect(_on_building_removed)
	state.unit_tile_check = _has_worker_at
	for building in state.buildings:
		_spawn_workers_for(building)


## Moves time forward: production, then posting jobs, then idle workers claiming.
func tick(delta: float) -> void:
	_produce(delta)
	_plan_timer += delta
	if _plan_timer >= PLAN_INTERVAL:
		_plan_timer = 0.0
		plan_jobs()
	_claim_timer += delta
	if _claim_timer >= CLAIM_INTERVAL:
		_claim_timer = 0.0
		for worker in workers:
			worker.try_claim(board, _service)


## Posts a haul job for every full load of goods a producing building has waiting.
## The goods go to the store that is cheapest to WALK to (not just nearest on the map),
## skipping stores that can't be reached. When a store is full the next one is tried.
func plan_jobs() -> void:
	for source in _state.buildings:
		var resource := source.type.produces
		if resource == null or source.storage.available_to_take(resource) < job_size:
			continue
		for store in _stores_by_walking_cost(source, resource):
			while source.storage.available_to_take(resource) >= job_size \
					and store.storage.free_space(resource) >= job_size:
				if board.post_haul(source, store, resource, job_size) == null:
					break
			if source.storage.available_to_take(resource) < job_size:
				break


## Adds a worker to a house without going through placement (used by spawning and tests).
func spawn_worker(type: UnitDef, home: PlacedBuilding) -> Worker:
	var free_tiles := _service.border_cells(home)
	if free_tiles.is_empty():
		return null
	var worker := Worker.new(type, home, free_tiles[0])
	workers.append(worker)
	worker.tile_entered.connect(_on_worker_tile_entered)
	worker_spawned.emit(worker)
	return worker


func workers_of(home: PlacedBuilding) -> Array[Worker]:
	return workers.filter(func(worker: Worker) -> bool: return worker.home == home)


func _produce(delta: float) -> void:
	for building in _state.buildings:
		var def := building.type
		if def.produces == null or def.produce_interval_seconds <= 0.0:
			continue
		var timer: float = _production_timers.get(building, 0.0) + delta
		while timer >= def.produce_interval_seconds:
			timer -= def.produce_interval_seconds
			building.storage.add_produced(def.produces, def.produce_amount)
		# If the store is full, don't save up time for a burst later.
		if building.storage.free_space(def.produces) == 0:
			timer = minf(timer, def.produce_interval_seconds)
		_production_timers[building] = timer


## Buildings that can take `job_size` of the resource (and don't make it themselves),
## cheapest walk from the source first. Stores nobody can walk to are left out.
func _stores_by_walking_cost(source: PlacedBuilding, resource: ResourceDef) -> Array[PlacedBuilding]:
	var ranked: Array[Array] = []
	for candidate in _state.buildings:
		if candidate == source or candidate.type.produces == resource:
			continue
		if candidate.storage.free_space(resource) < job_size:
			continue
		var cost := _service.building_route_cost(source, candidate)
		if cost >= 0.0:
			ranked.append([cost, candidate])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as float) < (b[0] as float))
	var result: Array[PlacedBuilding] = []
	for entry in ranked:
		result.append(entry[1])
	return result


func _spawn_workers_for(building: PlacedBuilding) -> void:
	var type := building.type.spawns_unit
	if type == null:
		return
	for i in building.type.spawn_limit - workers_of(building).size():
		spawn_worker(type, building)


func _on_building_placed(building: PlacedBuilding) -> void:
	_revalidate_all()
	_spawn_workers_for(building)


func _on_road_placed(_cell: Vector2i, _road: RoadDef) -> void:
	_revalidate_all()


## True if any worker stands on this tile (buildings can't be placed there).
func _has_worker_at(cell: Vector2i) -> bool:
	for worker in workers:
		if worker.tile == cell:
			return true
	return false


## A new building or road can block or change routes. Every busy worker checks its
## route, then every job whose target can no longer be reached is cancelled.
func _revalidate_all() -> void:
	for worker in workers:
		worker.revalidate(board, _service)
	_cancel_jobs_with_unreachable_targets()


func _cancel_jobs_with_unreachable_targets() -> void:
	var jobs: Array[Job] = board.open_jobs() + board.claimed_jobs()
	for job in jobs:
		# A walled-in pickup is not the target's fault: that job just waits (it stays open).
		if _service.border_cells(job.source).is_empty():
			continue
		if _service.building_route_cost(job.source, job.target) >= 0.0:
			continue
		var worker := job.claimed_by as Worker
		if worker != null:
			worker.release_job(board)
		board.cancel(job)


func _on_worker_tile_entered(cell: Vector2i) -> void:
	if wear != null:
		wear.record_step(cell)


## A building was demolished: its jobs are cancelled, its workers lose their home, and
## everyone busy plans again (the freed tiles may give shorter routes).
func _on_building_removed(building: PlacedBuilding) -> void:
	_production_timers.erase(building)
	_cancel_jobs_of(building)
	for worker in workers_of(building):
		worker.home = null
	_revalidate_all()


## Cancels every job that picks up from or delivers to this building. A worker on such a
## job lets go of it first (goods being carried go back to the pickup building), and the
## promises made on the other building are given back.
func _cancel_jobs_of(building: PlacedBuilding) -> void:
	var jobs: Array[Job] = board.open_jobs() + board.claimed_jobs()
	for job in jobs:
		if job.source != building and job.target != building:
			continue
		var worker := job.claimed_by as Worker
		if worker != null:
			worker.release_job(board)
		board.cancel(job)
