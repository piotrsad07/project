class_name Worker
extends RefCounted
## One worker's decisions. Loop: IDLE -> claim a job -> TO_PICKUP (walk to the source,
## take the goods) -> TO_TARGET (walk to the target, deliver) -> IDLE.
## A BUILD job: IDLE -> TO_PICKUP (walk to the site) -> WORKING (WorkerSystem adds building
## progress each frame) -> IDLE when the site is finished.
## This class never moves anything: it only says where to walk (`route`, in tiles).
## Whatever draws the worker walks the route, keeps `tile` up to date, and calls
## on_route_finished() when it arrives.

enum State { IDLE, TO_PICKUP, TO_TARGET, WORKING }

## Sent when there is a new route to walk (after claiming, after pickup, or after re-planning).
signal route_changed
## Sent when the worker steps onto a different tile (path wear counts these).
signal tile_entered(cell: Vector2i)
## Sent when the state changes (the debug label listens to this).
signal state_changed

var type: UnitDef
## The house this worker lives in.
var home: PlacedBuilding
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
	return "Idle"


## True while working at a construction site.
func is_building() -> bool:
	return state == State.WORKING


## If idle, claims the nearest open job and starts walking to its pickup. True if it got one.
func try_claim(board: JobBoard, service: PathfindingService) -> bool:
	if state != State.IDLE:
		return false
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
	if state == State.IDLE or state == State.WORKING:
		return true   # a builder is already standing at its site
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
	if job == null:
		return null
	match state:
		State.TO_PICKUP:
			return job.source
		State.TO_TARGET, State.WORKING:
			return job.target
	return null
