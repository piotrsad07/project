class_name GuardSystem
extends RefCounted
## The guards of the barracks: which half of the day each watches, and whether they stand at a
## watchtower, walk the patrol round the village, train at the barracks (no round possible) or
## rest. No nodes.

enum Role { REST, TOWER, TRAIN, PATROL }

## The patrol keeps this many tiles outside the outermost buildings.
const ROUTE_MARGIN := 2

var _state: GameState
var _system: WorkerSystem
var _service: PathfindingService
var _route: Array[Vector2i] = []
## The game hour the route was worked out: it grows with the village within the hour.
var _route_hour: int = -1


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
	return posts.find(tower) < int(guards().size() / 2.0)


func role(worker: Worker) -> Role:
	if not on_duty(worker):
		return Role.REST
	if tower_of(worker) != null:
		return Role.TOWER
	return Role.PATROL if route().size() > 1 else Role.TRAIN


## The patrol round: corners and edge middles of a box about the village, clockwise.
func route() -> Array[Vector2i]:
	var hour := int(_state.clock.total_hours) if _state.clock != null else 0
	if hour == _route_hour:
		return _route
	_route_hour = hour
	_route = []
	if _state.buildings.is_empty():
		return _route
	var box := Rect2i(_state.buildings[0].grid_position, Vector2i.ONE)
	for building in _state.buildings:
		for cell in building.cells():
			box = box.merge(Rect2i(cell, Vector2i.ONE))
	box = box.grow(ROUTE_MARGIN).intersection(_state.map.rect())
	var low := box.position
	var high := box.end - Vector2i.ONE
	var middle := Vector2i(int((low.x + high.x) / 2.0), int((low.y + high.y) / 2.0))
	for point: Vector2i in [low, Vector2i(middle.x, low.y), Vector2i(high.x, low.y), Vector2i(high.x, middle.y),
			high, Vector2i(middle.x, high.y), Vector2i(low.x, high.y), Vector2i(low.x, middle.y)]:
		var spot: Variant = _service.nearest_walkable(point)
		if spot != null and not _route.has(spot):
			_route.append(spot)
	return _route


## Where this guard should be now (null = nowhere to go, they rest where they are).
func place_of(worker: Worker) -> PlacedBuilding:
	match role(worker):
		Role.TOWER:
			return tower_of(worker)
		Role.TRAIN:
			return _state.workplace_of(worker)
		Role.PATROL:
			return null
	return _system.routine.sleeping_place(worker) if _system.routine != null else worker.home


## True while a guard stands at a watchtower.
func tower_manned() -> bool:
	return _system.workers.any(func(worker: Worker) -> bool:
		var task := worker.task as GuardTask
		return task != null and task.role == Role.TOWER and worker.state == Worker.State.PASTIME)


## True while a guard stands at a watchtower or walks the round.
func on_watch() -> bool:
	return tower_manned() or _system.workers.any(func(worker: Worker) -> bool:
		var task := worker.task as GuardTask
		return task != null and task.role == Role.PATROL)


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
