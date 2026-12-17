class_name WorkerAgent
extends UnitMover
## The visible worker: a capsule that walks the routes its Worker (in /logic) asks for,
## with a small label above it showing its state (for debugging).
## It keeps the Worker's `tile` up to date and tells it when a route is finished.

const LABEL_HEIGHT_FACTOR := 1.3

var worker: Worker
var _board: JobBoard
var _service: PathfindingService
var _map_view: MapView
var _label: Label3D
var _last_route_end: Vector2i


func setup(worker_logic: Worker, system: WorkerSystem, service: PathfindingService, map_view: MapView) -> void:
	worker = worker_logic
	_board = system.board
	_service = service
	_map_view = map_view
	base_speed = worker.type.move_speed * map_view.settings.tile_size
	speed_factor = _speed_factor_at
	position = map_view.footprint_center(worker.tile, Vector2i.ONE)
	_add_body()
	_add_label()
	worker.route_changed.connect(_follow_route)
	worker.state_changed.connect(_update_label)
	finished.connect(_on_finished)


func _process(delta: float) -> void:
	super._process(delta)
	worker.tile = _map_view.world_to_grid(position)


func _speed_factor_at(world_position: Vector3) -> float:
	return _service.speed_factor(_map_view.world_to_grid(world_position))


## Turns the worker's tile route into world positions and starts walking.
## The first tile is where the worker already stands, so it is skipped.
func _follow_route() -> void:
	var waypoints: Array[Vector3] = []
	for i in range(1, worker.route.size()):
		waypoints.append(_map_view.footprint_center(worker.route[i], Vector2i.ONE))
	_last_route_end = worker.route[-1]
	if waypoints.is_empty():
		# Already beside the building: nothing to walk, so it has arrived.
		follow(waypoints)
		_on_finished.call_deferred()
	else:
		follow(waypoints)


func _on_finished() -> void:
	worker.tile = _last_route_end
	worker.on_route_finished(_board, _service)


func _add_body() -> void:
	var tile_size := _map_view.settings.tile_size
	var body := MeshInstance3D.new()
	body.name = "Body"
	var mesh := CapsuleMesh.new()
	mesh.radius = tile_size * 0.2
	mesh.height = tile_size * 0.8
	var material := StandardMaterial3D.new()
	material.albedo_color = worker.type.color
	mesh.material = material
	body.mesh = mesh
	body.position = Vector3(0, mesh.height / 2.0, 0)
	add_child(body)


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


func _update_label() -> void:
	_label.text = worker.state_text()
