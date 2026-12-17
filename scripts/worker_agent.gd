class_name WorkerAgent
extends UnitMover
## The visible worker: a capsule that walks the routes its Worker (in /logic) asks for,
## with a small label above it showing its state (for debugging).
## It keeps the Worker's `tile` up to date and tells it when a route is finished.

const LABEL_HEIGHT_FACTOR := 1.3
## Seconds to wait between two safety-net rescues, so a broken state can't repeat every frame.
const RESCUE_COOLDOWN := 0.5

var worker: Worker
## How far the visible body (model and label) is pushed off the worker's real position by
## its soft body (see SoftSeparation and WorkersView). The real position never changes.
var body_offset: Vector3 = Vector3.ZERO
var _board: JobBoard
var _service: PathfindingService
var _map_view: MapView
var _label: Label3D
var _last_route_end: Vector2i
var _rescue_wait: float = 0.0


func setup(worker_logic: Worker, system: WorkerSystem, service: PathfindingService, map_view: MapView) -> void:
	worker = worker_logic
	_board = system.board
	_service = service
	_map_view = map_view
	base_speed = worker.type.move_speed * map_view.settings.tile_size
	speed_factor = _speed_factor_at
	turn_speed = worker.type.turn_speed
	corner_radius = worker.type.corner_radius * map_view.settings.tile_size
	corner_check = CornerCheck.make(map_view, service)
	position = map_view.footprint_center(worker.tile, Vector2i.ONE)
	_add_body()
	_add_label()
	worker.route_changed.connect(_follow_route)
	worker.state_changed.connect(_update_label)
	finished.connect(_on_finished)


func _process(delta: float) -> void:
	super._process(delta)
	worker.tile = _map_view.world_to_grid(position)
	_rescue_wait = maxf(_rescue_wait - delta, 0.0)
	check_stuck()


## Safety net: if the worker is on a solid tile, or should be moving but has speed 0,
## put it in the middle of the nearest walkable tile and plan again (or give up its
## job if there is no way). Does nothing in normal play.
func check_stuck() -> void:
	if _rescue_wait > 0.0:
		return
	var on_solid_tile := not _service.is_walkable(worker.tile)
	var cannot_move := is_moving() and current_speed() <= 0.0
	if not on_solid_tile and not cannot_move:
		return
	var rescue_tile: Variant = _service.nearest_walkable(worker.tile)
	if rescue_tile == null:
		return
	_rescue_wait = RESCUE_COOLDOWN
	worker.tile = rescue_tile
	position = _map_view.footprint_center(worker.tile, Vector2i.ONE)
	follow([])
	worker.revalidate(_board, _service)


func _speed_factor_at(world_position: Vector3) -> float:
	return _service.speed_factor(_map_view.world_to_grid(world_position))


## Turns the worker's tile route into world positions and starts walking.
## The first tile is the one the worker stands on. It is kept, so a worker that is
## off-centre (re-planning mid-walk) first returns to the middle of its own tile, which
## is known to be walkable, instead of cutting straight towards the second tile.
## An empty route means "stop".
func _follow_route() -> void:
	var waypoints: Array[Vector3] = []
	for cell in worker.route:
		waypoints.append(_map_view.footprint_center(cell, Vector2i.ONE))
	if not worker.route.is_empty():
		_last_route_end = worker.route[-1]
	follow(waypoints)


func _on_finished() -> void:
	worker.tile = _last_route_end
	_face_the_door(worker.destination_building())
	worker.on_route_finished(_board, _service)


## On arrival the worker looks at the door it came to use. (door_direction points from the
## building out to the entrance tile, so the worker looks the opposite way.)
func _face_the_door(building: PlacedBuilding) -> void:
	if building == null:
		return
	var door := building.door_direction()
	face(Vector3(-door.x, 0.0, -door.y))

func _add_body() -> void:
	model = UnitModel.create(worker.type.color, _map_view.settings.tile_size)
	add_child(model)

func _add_label() -> void:
	_label = Label3D.new()
	_label.name = "StateLabel"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.008
	_label.font_size = 36
	_label.outline_size = 10
	_label.position = Vector3(0, _map_view.settings.tile_size * LABEL_HEIGHT_FACTOR, 0)
	add_child(_label)
	_update_label()


## Moves the visible body (model and label) to this offset from the real position.
func set_body_offset(offset: Vector3) -> void:
	body_offset = Vector3(offset.x, 0.0, offset.z)
	model.position = body_offset
	_label.position = Vector3(body_offset.x, _map_view.settings.tile_size * LABEL_HEIGHT_FACTOR, body_offset.z)


## Where the worker is drawn: its real position plus the soft-body offset.
func body_position() -> Vector3:
	return position + body_offset


## The soft body's radius in world units.
func body_radius() -> float:
	return worker.type.body_radius * _map_view.settings.tile_size


## Shows the name and state above the worker, and hides it while it works inside a building.
func _update_label() -> void:
	_label.text = "%s\n%s" % [worker.display_name, worker.state_text()]
	visible = not worker.is_at_work()
