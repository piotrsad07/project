class_name WorkerWalk
extends RefCounted
## How a settler walks: planning a route, stepping along it, arriving.


## Walks for `delta` seconds along the route. On arrival the worker faces the door it came to
## use (or the tree it will chop) and its task deals with the arrival.
static func walk(worker: Worker, delta: float) -> void:
	if not worker.walker.is_moving():
		return
	var arrived_now := worker.walker.advance(delta)
	if worker.is_riding():
		worker._train_general(SkillDef.Training.RIDING, delta)
	else:
		worker._train_general(SkillDef.Training.WALKING, delta)
	if worker.carried_amount > 0:
		worker._train_general(SkillDef.Training.CARRYING, delta)
	worker.tile = Vector2i(floori(worker.walker.position.x), floori(worker.walker.position.y))
	if arrived_now:
		_arrive(worker)


## Safety net: if the worker is on a solid tile, or should be walking but has speed 0, it is
## put in the middle of the nearest walkable tile and plans again (or gives up its job if there
## is no way). Does nothing in normal play. True if it was rescued.
static func check_stuck(worker: Worker, service: PathfindingService) -> bool:
	var on_solid_tile := not service.is_walkable(worker.tile)
	var cannot_move := worker.walker.is_moving() and worker.walker.current_speed() <= 0.0
	if not on_solid_tile and not cannot_move:
		return false
	var rescue_tile: Variant = service.nearest_walkable(worker.tile)
	if rescue_tile == null:
		return false
	worker.tile = rescue_tile
	worker.walker.position = Worker.tile_centre(worker.tile)
	worker.walker.stop()
	worker.revalidate()
	return true


static func _arrive(worker: Worker) -> void:
	worker.tile = worker._route_end
	var building := worker.destination_building()
	if building != null:
		var door := building.door_direction()
		worker.walker.face(Vector2(-door.x, -door.y))   # door_direction points out of the building
	worker.on_route_finished()
	if worker.state == Worker.State.CHOPPING:
		worker.walker.face(Vector2(worker.tree_cell - worker.tile))
	elif worker.state == Worker.State.GATHERING_HERBS:
		worker.walker.face(Vector2(worker.herb_cell - worker.tile))
	elif worker.state == Worker.State.PICKING:
		worker.walker.face(Vector2(worker.bush_cell - worker.tile))
	elif worker.state == Worker.State.MINING:
		worker.walker.face(Vector2(worker.rock_cell - worker.tile))
	elif worker.state == Worker.State.CLEARING:
		worker.walker.face(Vector2((worker.task as ClearTileTask).cell - worker.tile))
	worker.arrived.emit()


## Works out the smoothed route from the worker's tile to the building's entrance tile.
static func plan_route_to(worker: Worker, building: PlacedBuilding, service: PathfindingService) -> bool:
	var path := service.find_path_to_building(worker.tile, building)
	if path.is_empty():
		return false
	worker.route = PathSmoother.smooth(path, service)
	worker.route_changed.emit()
	return true


## Works out the smoothed route from the worker's tile to a tile beside `cell`.
static func plan_route_next_to(worker: Worker, cell: Vector2i, service: PathfindingService) -> bool:
	var path := service.find_path_next_to(worker.tile, cell)
	if path.is_empty():
		return false
	worker.route = PathSmoother.smooth(path, service)
	worker.route_changed.emit()
	return true


## Works out the smoothed route from the worker's tile to `cell` itself.
static func plan_route_to_tile(worker: Worker, cell: Vector2i, service: PathfindingService) -> bool:
	var path := service.find_path(worker.tile, cell)
	if path.is_empty():
		return false
	worker.route = PathSmoother.smooth(path, service)
	worker.route_changed.emit()
	return true
