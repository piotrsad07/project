class_name Worker
extends RefCounted
## One worker's decisions. Loop: IDLE -> claim a job -> TO_PICKUP (walk to the source,
## take the goods) -> TO_TARGET (walk to the target, deliver) -> IDLE.
## A BUILD job: IDLE -> TO_PICKUP (walk to the site) -> WORKING (WorkerSystem adds building
## progress each frame) -> IDLE when the site is finished.
## This class never moves anything: it only says where to walk (`route`, in tiles).
## Whatever draws the worker walks the route, keeps `tile` up to date, and calls
## on_route_finished() when it arrives.

## An assigned worker (see AssignWorkerCommand): TO_WORKPLACE (walk to its building's door) ->
## AT_WORKPLACE (inside, producing) until it is unassigned, then IDLE. It never claims jobs.

enum State { IDLE, TO_PICKUP, TO_TARGET, WORKING, TO_WORKPLACE, AT_WORKPLACE }

## Sent when there is a new route to walk (after claiming, after pickup, or after re-planning).
signal route_changed
## Sent when the worker steps onto a different tile (path wear counts these).
signal tile_entered(cell: Vector2i)
## Sent when the state changes (the debug label listens to this).
signal state_changed

var type: UnitDef
## The worker's name, e.g. "Aldric" (given by the WorkerSystem).
var display_name: String = ""
## The house this worker lives in.
var home: PlacedBuilding
## The building this worker is assigned to (null = hauler/builder). GameState decides it;
## the WorkerSystem passes it on through go_to_work() and leave_work().
var workplace: PlacedBuilding
## The tile the worker is standing on now.
var tile: Vector2i:
	set(value):
		if value == tile:
			return
		tile = value
		tile_entered.emit(value)
var state: State = State.IDLE
var job: Job
## What the worker is carrying (only while TO_TARGET).
var carried_resource: ResourceDef
var carried_amount: int = 0
## Tiles to walk, already smoothed. Empty when idle.
var route: Array[Vector2i] = []


func _init(unit_type: UnitDef, home_building: PlacedBuilding, start_tile: Vector2i) -> void:
	type = unit_type
	home = home_building
	tile = start_tile


## Text for the debug label above the worker.
func state_text() -> String:
	match state:
		State.TO_PICKUP:
			return "To pickup"
		State.TO_TARGET:
			return "Carrying %d %s" % [carried_amount, carried_resource.display_name.to_lower()]
		State.WORKING:
			return "Building"
		State.TO_WORKPLACE:
			return "Going to work"
		State.AT_WORKPLACE:
			return "Working inside"
	return "Idle"


## The worker's profession: its workplace's (e.g. woodcutter), or its unit's default (hauler).
func profession() -> ProfessionDef:
	if workplace != null and workplace.type.required_profession != null:
		return workplace.type.required_profession
	return type.default_profession


## Profession name for the UI ("Hauler" if the unit has no default profession).
func profession_name() -> String:
	var current := profession()
	return current.display_name if current != null else "Hauler"


## True while inside its workplace (only then does it count for production).
func is_at_work() -> bool:
	return state == State.AT_WORKPLACE


## Starts the permanent job: drops any haul or build job and walks to the building's door.
## If there is no way there yet, it waits (call retry_walk_to_work later).
func go_to_work(building: PlacedBuilding, board: JobBoard, service: PathfindingService) -> void:
	release_job(board)
	workplace = building
	_set_state(State.TO_WORKPLACE)
	_walk_to_work(service)


## Ends the permanent job: the worker steps out of the door and is idle (free for jobs).
func leave_work() -> void:
	workplace = null
	route = []
	route_changed.emit()
	_set_state(State.IDLE)


## An assigned worker that found no way to its workplace tries again. True if walking (or there).
func retry_walk_to_work(service: PathfindingService) -> bool:
	if state != State.TO_WORKPLACE or not route.is_empty():
		return state == State.TO_WORKPLACE or state == State.AT_WORKPLACE
	return _walk_to_work(service)


func _walk_to_work(service: PathfindingService) -> bool:
	if tile == workplace.entrance_cell():
		route = []
		route_changed.emit()
		_set_state(State.AT_WORKPLACE)
		return true
	if _plan_route_to(workplace, service):
		return true
	route = []
	route_changed.emit()
	return false


## True while working at a construction site.
func is_building() -> bool:
	return state == State.WORKING


## If idle, claims the nearest open job and starts walking to its pickup. True if it got one.
func try_claim(board: JobBoard, service: PathfindingService) -> bool:
	if state != State.IDLE or workplace != null:
		return false   # assigned workers never take haul or build jobs
	var claimed := board.claim_nearest(self, tile, service, type.carry_capacity)
	if claimed == null:
		return false
	job = claimed
	if not _plan_route_to(job.source, service):
		board.release(job)
		job = null
		return false
	_set_state(State.TO_PICKUP)
	return true


## Call when the worker has walked its whole route. Picks up or delivers.
func on_route_finished(board: JobBoard, service: PathfindingService) -> void:
	match state:
		State.TO_PICKUP:
			if job.type == Job.Type.BUILD:
				route = []
				_set_state(State.WORKING)
			else:
				_pick_up(board, service)
		State.TO_TARGET:
			_deliver(board)
		State.TO_WORKPLACE:
			route = []
			_set_state(State.AT_WORKPLACE)


## The building work is done (WorkerSystem calls this): the BUILD job ends and the worker is idle.
func finish_building(board: JobBoard) -> void:
	if state != State.WORKING:
		return
	board.complete(job)
	job = null
	route = []
	_set_state(State.IDLE)


## Call when a building or road has been placed. Re-plans the route from where the
## worker is now. If there is no way to the destination any more, the job goes back
## to the board (goods already picked up go back to the source). True if still working.
func revalidate(board: JobBoard, service: PathfindingService) -> bool:
	if state == State.IDLE or state == State.WORKING or state == State.AT_WORKPLACE:
		return true   # a builder is already standing at its site, a worker is inside
	if state == State.TO_WORKPLACE:
		_walk_to_work(service)   # no way yet: it waits and retries (it keeps its workplace)
		return true
	var destination := job.source if state == State.TO_PICKUP else job.target
	if _plan_route_to(destination, service):
		return true
	release_job(board)
	return false


## Gives the current job back to the board and goes idle.
func release_job(board: JobBoard) -> void:
	if job == null:
		return
	if state == State.TO_TARGET:
		# Put the goods back at the source and promise them to the job again.
		job.source.storage.put_back(carried_resource, carried_amount)
		job.source.storage.reserve_take(carried_resource, carried_amount)
		carried_amount = 0
		carried_resource = null
	board.release(job)
	job = null
	route = []
	# Tell whatever draws the worker that the old route no longer applies.
	route_changed.emit()
	_set_state(State.IDLE)


func _pick_up(board: JobBoard, service: PathfindingService) -> void:
	job.source.storage.take_reserved(job.resource, job.amount)
	carried_resource = job.resource
	carried_amount = job.amount
	if _plan_route_to(job.target, service):
		_set_state(State.TO_TARGET)
	else:
		# Picked up, but there is no way to the target: set the goods back down.
		_set_state(State.TO_TARGET)
		release_job(board)


func _deliver(board: JobBoard) -> void:
	job.target.storage.receive_reserved(job.resource, job.amount)
	board.complete(job)
	job = null
	carried_amount = 0
	carried_resource = null
	route = []
	_set_state(State.IDLE)


## Works out the smoothed route from the worker's tile to a tile beside the building.
func _plan_route_to(building: PlacedBuilding, service: PathfindingService) -> bool:
	var path := service.find_path_to_building(tile, building)
	if path.is_empty():
		return false
	route = PathSmoother.smooth(path, service)
	route_changed.emit()
	return true


func _set_state(new_state: State) -> void:
	state = new_state
	state_changed.emit()


## The building the worker is walking to right now (null when idle).
func destination_building() -> PlacedBuilding:
	if state == State.TO_WORKPLACE or state == State.AT_WORKPLACE:
		return workplace
	if job == null:
		return null
	match state:
		State.TO_PICKUP:
			return job.source
		State.TO_TARGET, State.WORKING:
			return job.target
	return null
