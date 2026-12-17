class_name WorkerSystem
extends RefCounted
## Runs the work side of the game: producing goods, posting jobs, spawning workers
## from houses and keeping them busy. Call tick() every frame with the time passed.
## Create the PathfindingService BEFORE this, so it has already updated its tiles when
## a building or road is placed and this class reacts to it.

## Sent when a house has spawned a worker.
signal worker_spawned(worker: Worker)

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


## Posts a haul job for every full load of goods a producing building has waiting,
## taking it to the nearest building that holds that resource but doesn't make it.
func plan_jobs() -> void:
	for source in _state.buildings:
		var resource := source.type.produces
		if resource == null:
			continue
		while source.storage.available_to_take(resource) >= job_size:
			var target := _nearest_store(source, resource, job_size)
			if target == null or board.post_haul(source, target, resource, job_size) == null:
				break


## Adds a worker to a house without going through placement (used by spawning and tests).
func spawn_worker(type: UnitDef, home: PlacedBuilding) -> Worker:
	var start: Variant = _free_tile_beside(home)
	if start == null:
		return null
	var worker := Worker.new(type, home, start)
	workers.append(worker)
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


func _nearest_store(source: PlacedBuilding, resource: ResourceDef, amount: int) -> PlacedBuilding:
	var best: PlacedBuilding = null
	var best_distance := INF
	for candidate in _state.buildings:
		if candidate == source or candidate.type.produces == resource:
			continue
		if candidate.storage.free_space(resource) < amount:
			continue
		var distance := (candidate.grid_position - source.grid_position).abs()
		var manhattan: float = distance.x + distance.y
		if manhattan < best_distance:
			best = candidate
			best_distance = manhattan
	return best


func _free_tile_beside(building: PlacedBuilding) -> Variant:
	var cells := _service.border_cells(building)
	return cells[0] if not cells.is_empty() else null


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


## A new building or road can block or change routes: every busy worker checks.
func _revalidate_all() -> void:
	for worker in workers:
		worker.revalidate(board, _service)
