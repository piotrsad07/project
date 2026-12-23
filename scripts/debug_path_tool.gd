class_name DebugPathTool
extends Node3D
## Debug tool: press P (Input Map action debug_path) to switch it on, click a start
## tile, then an end tile. It draws the tile route as yellow markers, the smoothed
## route as a white line, and sends a worker walking along the smoothed route.
## Click again to start a new route. Press P again (or Esc) to switch it off.

## Sent with a text for the player: what to click next, or the result.
signal status(message: String)

const MARKER_HEIGHT := 0.12
const LINE_HEIGHT := 0.3
const PATH_COLOR := Color(1.0, 0.9, 0.1)
const START_COLOR := Color(0.2, 0.6, 1.0)
const END_COLOR := Color(1.0, 0.3, 0.2)
const SMOOTH_COLOR := Color(1.0, 1.0, 1.0)

var _state: GameState
var _pathfinding: PathfindingService
var _map_view: MapView
var _camera_rig: CameraController
var _worker_type: UnitDef
var _is_active: bool = false
var _start: Variant = null  # Vector2i once the first tile is chosen, otherwise null.
var _markers: Node3D
var _worker: UnitMover
## The smoothed route of the last path, as tiles. Used by tests.
var last_smoothed: Array[Vector2i] = []


func setup(state: GameState, pathfinding: PathfindingService, map_view: MapView,
		camera_rig: CameraController, worker_type: UnitDef) -> void:
	_state = state
	_pathfinding = pathfinding
	_map_view = map_view
	_camera_rig = camera_rig
	_worker_type = worker_type
	_markers = Node3D.new()
	_markers.name = "Markers"
	add_child(_markers)


func is_active() -> bool:
	return _is_active


func set_active(active: bool) -> void:
	_is_active = active
	_start = null
	_clear_markers()
	_remove_worker()
	status.emit("Debug path: click the start tile" if active else "Debug path off")


## The worker that is walking the route, or null.
func get_worker() -> UnitMover:
	return _worker


## Works out the route between two tiles, draws it, and sends a worker along it.
func show_path(from: Vector2i, to: Vector2i) -> void:
	_clear_markers()
	_remove_worker()
	last_smoothed = []
	var path := _pathfinding.find_path(from, to)
	if path.is_empty():
		_add_marker(from, START_COLOR)
		status.emit("No path from (%d,%d) to (%d,%d)" % [from.x, from.y, to.x, to.y])
		return
	for cell in path:
		_add_marker(cell, PATH_COLOR)
	_add_marker(from, START_COLOR)
	_add_marker(to, END_COLOR)
	last_smoothed = PathSmoother.smooth(path, _pathfinding)
	_draw_line(last_smoothed)
	if last_smoothed.size() >= 2:
		_send_worker(last_smoothed)
	status.emit("Path: %d tiles, smoothed to %d waypoints, cost %.1f. Click a new start tile." % [
		path.size(), last_smoothed.size(), PathSmoother.route_cost(last_smoothed, _pathfinding)])


func _unhandled_input(event: InputEvent) -> void:
	if DebugKeys.pressed(event, &"debug_path"):
		set_active(not _is_active)
	elif not _is_active:
		return
	elif event.is_action_pressed("build_cancel"):
		set_active(false)
	elif event is InputEventMouseButton and event.is_action_pressed("build_place"):
		_on_click((event as InputEventMouseButton).position)
	else:
		return
	get_viewport().set_input_as_handled()


func _on_click(screen_position: Vector2) -> void:
	var hit: Variant = _camera_rig.ground_point_at(screen_position)
	if hit == null:
		return
	var cell := _map_view.world_to_grid(hit as Vector3)
	if not _state.is_on_map(cell):
		return
	if _start == null:
		_start = cell
		_clear_markers()
		_remove_worker()
		_add_marker(cell, START_COLOR)
		status.emit("Start (%d,%d). Now click the end tile." % [cell.x, cell.y])
	else:
		show_path(_start as Vector2i, cell)
		_start = null


## Puts a worker on the first tile and walks it along the smoothed route.
func _send_worker(route: Array[Vector2i]) -> void:
	_worker = UnitMover.new()
	_worker.name = "Worker"
	_worker.base_speed = _worker_type.move_speed * _map_view.settings.tile_size
	_worker.speed_factor = _speed_factor_at
	_worker.model = UnitModel.create(_worker_type.color, _map_view.settings.tile_size, true)
	_worker.turn_speed = _worker_type.turn_speed
	_worker.corner_radius = _worker_type.corner_radius * _map_view.settings.tile_size
	_worker.corner_check = CornerCheck.make(_map_view, _pathfinding)
	_worker.add_child(_worker.model)
	add_child(_worker)
	var waypoints: Array[Vector3] = []
	for cell in route:
		waypoints.append(_map_view.footprint_center(cell, Vector2i.ONE))
	_worker.ground_height = _map_view.ground_height
	_worker.position = waypoints[0]
	_worker.follow(waypoints)


## How fast the worker goes at a world position: the factor of the tile under it.
func _speed_factor_at(world_position: Vector3) -> float:
	return _pathfinding.speed_factor(_map_view.world_to_grid(world_position))


func _remove_worker() -> void:
	if _worker != null:
		_worker.queue_free()
		_worker = null


## Adds the smoothed route as a line. A line needs at least 2 points, so a shorter route
## (empty, or a single tile) draws nothing; the old line is already gone because
## `_clear_markers` runs at the start of every `show_path`.
func _draw_line(route: Array[Vector2i]) -> void:
	var line := _build_line(route)
	if line == null:
		return
	var instance := MeshInstance3D.new()
	instance.name = "SmoothedLine"
	PhotoMode.mark_overlay(instance)
	instance.mesh = line
	_markers.add_child(instance)


## The line mesh for a route, or null when the route has fewer than 2 points
## (Godot logs an error every frame for a line with a single vertex).
func _build_line(route: Array[Vector2i]) -> ImmediateMesh:
	if route.size() < 2:
		return null
	var line := ImmediateMesh.new()
	line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for cell in route:
		line.surface_add_vertex(_map_view.footprint_center(cell, Vector2i.ONE) + Vector3(0, LINE_HEIGHT, 0))
	line.surface_end()
	line.surface_set_material(0, _unshaded(SMOOTH_COLOR))
	return line

func _add_marker(cell: Vector2i, color: Color) -> void:
	var marker := MeshInstance3D.new()
	PhotoMode.mark_overlay(marker)
	var mesh := BoxMesh.new()
	var size := _map_view.settings.tile_size * 0.5
	mesh.size = Vector3(size, MARKER_HEIGHT, size)
	mesh.material = _unshaded(color)
	marker.mesh = mesh
	marker.position = _map_view.footprint_center(cell, Vector2i.ONE) + Vector3(0, 0.15, 0)
	_markers.add_child(marker)


func _unshaded(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _clear_markers() -> void:
	for marker in _markers.get_children():
		marker.queue_free()
