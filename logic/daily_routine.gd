class_name DailyRoutine
extends RefCounted
## The rules of a settler's day (no nodes): what part of the day it is, and where an off-duty
## worker goes (home, or a tavern in the evening). Numbers: DailyRoutineDef.

enum Phase { WORK, EVENING, NIGHT }

## Sent when a worker sits down in a tavern.
@warning_ignore("unused_signal")
signal tavern_visited(worker: Worker, tavern: PlacedBuilding)

var def: DailyRoutineDef
## The dice for tavern visits. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## Every worker (the WorkerSystem's own list), to count who sits where.
var workers: Array[Worker]
## True while the charter's "Long days" rule keeps everyone working past evening.
var works_late := false

var _state: GameState
var _service: PathfindingService


func _init(routine_def: DailyRoutineDef, state: GameState, service: PathfindingService, all_workers: Array[Worker]) -> void:
	def = routine_def
	_state = state
	_service = service
	workers = all_workers
	rng.randomize()


func phase() -> Phase:
	var hour := _state.clock.hour()
	if _is_between(hour, def.work_start_hour, def.work_end_hour):
		return Phase.WORK
	if _is_between(hour, def.work_end_hour, def.sleep_hour):
		return Phase.EVENING
	return Phase.NIGHT


func is_off_duty() -> bool:
	return phase() != Phase.WORK and not works_late


## What a worker who has just stopped working does now.
func off_duty_task(worker: Worker) -> WorkerTask:
	if phase() == Phase.EVENING and not worker.is_child() and rng.randf() < def.tavern_chance:
		var tavern := _nearest_tavern(worker)
		if tavern != null:
			return TavernTask.new(tavern, self, _service)
	return HomeTask.new(self, _service)


## Where an off-duty worker goes: their house, or without one the nearest finished storehouse
## or goods pile to sleep beside. Null if there is nothing to walk to.
func sleeping_place(worker: Worker) -> PlacedBuilding:
	if worker.home != null:
		return worker.home
	return _nearest(worker, func(building: PlacedBuilding) -> bool:
		return building.is_warehouse() or (building.type.is_pile and not building.is_owned_pile()))


func is_standing(building: PlacedBuilding) -> bool:
	return _state.buildings.has(building)


## The settlers sitting in this tavern now.
func tavern_guests(tavern: PlacedBuilding) -> Array[Worker]:
	return workers.filter(func(worker: Worker) -> bool:
		return worker.state == Worker.State.AT_TAVERN and worker.destination_building() == tavern)


## The nearest finished tavern with a free seat (seats are taken from the moment one sets off).
func _nearest_tavern(worker: Worker) -> PlacedBuilding:
	return _nearest(worker, func(building: PlacedBuilding) -> bool:
		return building.type.seats > 0 and _taken_seats(building) < building.type.seats)


func _taken_seats(tavern: PlacedBuilding) -> int:
	return workers.filter(func(worker: Worker) -> bool:
		return worker.task is TavernTask and worker.destination_building() == tavern).size()


## The cheapest to walk to of the finished buildings that `wanted` accepts, or null.
func _nearest(worker: Worker, wanted: Callable) -> PlacedBuilding:
	var best: PlacedBuilding = null
	var best_cost := INF
	for building in _state.buildings:
		if building.is_under_construction() or not wanted.call(building):
			continue
		var path := _service.find_path_to_building(worker.tile, building)
		if path.is_empty():
			continue
		var cost := _service.path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = building
	return best


## True if `hour` is in [from, to), also when the span passes midnight.
static func _is_between(hour: int, from: int, to: int) -> bool:
	if from <= to:
		return hour >= from and hour < to
	return hour >= from or hour < to
