class_name DailyRoutine
extends RefCounted
## The rules of a settler's day (no nodes): what part of the day it is, and where an off-duty
## worker goes (home, or a tavern in the evening). Numbers: DailyRoutineDef.

enum Phase { WORK, EVENING, NIGHT }

## Sent when a worker sits down in a tavern.
@warning_ignore("unused_signal")
signal tavern_visited(worker: Worker, tavern: PlacedBuilding)

## Sent when a settler has had a hot bath.
@warning_ignore("unused_signal")
signal bathed(worker: Worker, points: int)

## Sent when a settler starts a pastime.
@warning_ignore("unused_signal")
signal pastime_enjoyed(worker: Worker)

var def: DailyRoutineDef
## Gardens, pastimes and stories (null if the def has no free_time).
## Set by WorkerSystem: guards take some watchtowers themselves.
var guards: GuardSystem
var free_time: FreeTime
## The gathering of this evening, or null. Set it with call_gathering().
var gathering: EveningGathering
## True on the charter's day of rest (WorkerSystem sets it).
var rest_day := false
## The dice for tavern visits, pastimes and stories. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## Every worker (the WorkerSystem's own list), to count who sits where.
var workers: Array[Worker]
## True while the charter's "Long days" rule keeps everyone working past evening.
var works_late := false
## Work ends this many hours early today (a wedding). Weddings sets it.
var early_hours: int = 0

var _state: GameState
var _service: PathfindingService


func _init(routine_def: DailyRoutineDef, state: GameState, service: PathfindingService, all_workers: Array[Worker]) -> void:
	def = routine_def
	_state = state
	_service = service
	workers = all_workers
	rng.randomize()
	if def.free_time != null:
		free_time = FreeTime.new(def.free_time, self, state, service)


## The part of this settler's day, by their workplace's hours. With no settler: the village's.
func phase(worker: Worker = null) -> Phase:
	var hour := _state.clock.hour()
	var place := worker.workplace if worker != null else null
	var own := def.hours_for(0, 0) if place == null else def.hours_for(place.hours_length, place.hours_shift)
	var day := _state.clock.def.hours_per_day
	var end := posmod(own.y - early_hours, day)
	if _is_between(hour, posmod(own.x, day), end):
		return Phase.WORK
	if _is_between(hour, end, posmod(own.z, day)):
		return Phase.EVENING
	return Phase.NIGHT


func is_off_duty(worker: Worker = null) -> bool:
	return rest_day or (phase(worker) != Phase.WORK and (not works_late or early_hours > 0))


## Call once per simulation step.
func tick() -> void:
	if gathering != null and (phase() != Phase.EVENING or not is_standing(gathering.place)):
		gathering = null
	if free_time != null:
		free_time.tick()


## Calls the guests together for this evening, replacing a gathering already on (a wedding
## outranks a tale). Those off duty set off now, the others when they stop work.
## False if it isn't evening.
func call_gathering(called: EveningGathering) -> bool:
	if phase() != Phase.EVENING or not is_standing(called.place):
		return false
	gathering = called
	for worker in workers:
		if called.invites(worker) and _is_free_to_come(worker):
			worker.begin(GatheringTask.new(called, self, _service))
	return true


func _is_free_to_come(worker: Worker) -> bool:
	if phase(worker) == Phase.NIGHT:
		return false   # an early shift is already asleep
	if worker.task is HomeTask or worker.task is TavernTask or worker.task is PastimeTask \
			or worker.task is GatheringTask:
		return true
	return is_off_duty(worker) and worker.can_stop_work()


## What a worker who has just stopped working does now.
func off_duty_task(worker: Worker) -> WorkerTask:
	if gathering != null and gathering.invites(worker) \
			and not _service.find_path_to_building(worker.tile, gathering.place).is_empty():
		return GatheringTask.new(gathering, self, _service)
	var tower := _watch_for(worker)
	if tower != null:
		return PastimeTask.new(PastimeTask.Kind.WATCH, tower.entrance_cell(), self, _service)
	if phase(worker) == Phase.EVENING and not worker.is_child() and rng.randf() < def.tavern_chance:
		var tavern := _nearest_tavern(worker)
		if tavern != null:
			return TavernTask.new(tavern, self, _service)
	if free_time != null:
		var pastime := free_time.pastime_for(worker)
		if pastime != null:
			return pastime
	return HomeTask.new(self, _service)


## The watchtower this settler stands at tonight, or null. Healthy grown-ups take turns, one
## per tower; the night counts as the day it began.
func _watch_for(worker: Worker) -> PlacedBuilding:
	if free_time == null or phase(worker) == Phase.WORK or worker.hero != &"" or worker.is_child() or worker.is_ill():
		return null
	var towers := _state.buildings.filter(func(building: PlacedBuilding) -> bool:
		return building.type.keeps_watch and not building.is_under_construction() \
				and (guards == null or not guards.covers_tower(building)))
	if towers.is_empty() or guards != null and guards.guards().has(worker):
		return null
	var ids: Array = workers.filter(func(w: Worker) -> bool: return w.hero == &"" and not w.is_child() and not w.is_ill()) \
			.map(func(w: Worker) -> int: return w.settler_id)
	ids.sort()
	var night := _state.clock.day() - (1 if _state.clock.hour() < def.work_start_hour else 0)
	for i in mini(towers.size(), ids.size()):
		if ids[(night + i) % ids.size()] == worker.settler_id \
				and not _service.find_path(worker.tile, towers[i].entrance_cell()).is_empty():
			return towers[i]
	return null


## True while somebody stands at a watchtower.
func watch_posted() -> bool:
	if guards != null and guards.tower_manned():
		return true
	return workers.any(func(worker: Worker) -> bool:
		var task := worker.task as PastimeTask
		return task != null and task.kind == PastimeTask.Kind.WATCH and worker.state == Worker.State.PASTIME)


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
