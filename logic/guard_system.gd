class_name GuardSystem
extends RefCounted
## The guards of the barracks: which half of the day each watches, and whether they stand at a
## watchtower, train at the barracks or rest. No nodes.

enum Role { REST, TOWER, TRAIN }

var _state: GameState
var _system: WorkerSystem
var _service: PathfindingService


func _init(state: GameState, system: WorkerSystem, service: PathfindingService) -> void:
	_state = state
	_system = system
	_service = service


## The guards of finished barracks, in settler-number order.
func guards() -> Array[Worker]:
	var found: Array[Worker] = _system.workers.filter(func(worker: Worker) -> bool:
		var place := _state.workplace_of(worker)
		return place != null and place.type.is_barracks and not place.is_under_construction())
	found.sort_custom(func(a: Worker, b: Worker) -> bool: return a.settler_id < b.settler_id)
	return found


## Every other guard takes the night.
func on_night_shift(worker: Worker) -> bool:
	return guards().find(worker) % 2 == 1


func on_duty(worker: Worker) -> bool:
	var routine := _system.routine
	if routine == null:
		return not on_night_shift(worker)
	return (routine.phase(worker) == DailyRoutine.Phase.WORK) != on_night_shift(worker)


## Finished watchtowers, in building order.
func towers() -> Array[PlacedBuilding]:
	return _state.buildings.filter(func(building: PlacedBuilding) -> bool:
		return building.type.keeps_watch and not building.is_under_construction())


## The tower this guard mans on their shift: the guards of a shift fill the towers first.
func tower_of(worker: Worker) -> PlacedBuilding:
	var night := on_night_shift(worker)
	var shift := guards().filter(func(other: Worker) -> bool: return on_night_shift(other) == night)
	var index := shift.find(worker)
	var posts := towers()
	return posts[index] if index >= 0 and index < posts.size() else null


## True if a guard takes this tower at night, so no ordinary settler has to.
func covers_tower(tower: PlacedBuilding) -> bool:
	var posts := towers()
	return posts.find(tower) < guards().size() / 2


func role(worker: Worker) -> Role:
	if not on_duty(worker):
		return Role.REST
	return Role.TOWER if tower_of(worker) != null else Role.TRAIN


## Where this guard should be now (null = nowhere to go, they rest where they are).
func place_of(worker: Worker) -> PlacedBuilding:
	match role(worker):
		Role.TOWER:
			return tower_of(worker)
		Role.TRAIN:
			return _state.workplace_of(worker)
	return _system.routine.sleeping_place(worker) if _system.routine != null else worker.home


## True while a guard stands at a watchtower.
func tower_manned() -> bool:
	return _system.workers.any(func(worker: Worker) -> bool:
		var task := worker.task as GuardTask
		return task != null and task.role == Role.TOWER and worker.state == Worker.State.PASTIME)


## The claim loop: true if this settler is a guard and has been seen to.
func keep(worker: Worker) -> bool:
	var place := _state.workplace_of(worker)
	if place == null or not place.type.is_barracks or place.is_under_construction():
		return false
	if worker.task is GuardTask or worker.task is EatTask or worker.try_start_meal():
		return true
	if worker.carried_amount == 0:
		worker.begin(GuardTask.new(self, _service))
	return true
