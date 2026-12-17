class_name DebugPathTool
extends Node3D
## Debug tool: press P (Input Map action debug_path) to switch it on, click a start
## tile, then an end tile, and the cheapest route is drawn as yellow markers.
## Click again to start a new route. Press P again (or Esc) to switch it off.

## Sent with a text for the player: what to click next, or the result.
signal status(message: String)

const MARKER_HEIGHT := 0.12
const PATH_COLOR := Color(1.0, 0.9, 0.1)
const START_COLOR := Color(0.2, 0.6, 1.0)
const END_COLOR := Color(1.0, 0.3, 0.2)

var _state: GameState
var _pathfinding: PathfindingService
var _map_view: MapView
var _camera_rig: CameraController
var _is_active: bool = false
var _start: Variant = null  # Vector2i once the first tile is chosen, otherwise null.
var _markers: Node3D


func setup(state: GameState, pathfinding: PathfindingService, map_view: MapView,
		camera_rig: CameraController) -> void:
	_state = state
	_pathfinding = pathfinding
	_map_view = map_view
	_camera_rig = camera_rig
	_markers = Node3D.new()
	_markers.name = "Markers"
	add_child(_markers)


func is_active() -> bool:
	return _is_active


func set_active(active: bool) -> void:
	_is_active = active
	_start = null
	_clear_markers()
	status.emit("Debug path: click the start tile" if active else "Debug path off")


## Works out the route between two tiles, draws it, and says how it went.
func show_path(from: Vector2i, to: Vector2i) -> void:
	_clear_markers()
	var path := _pathfinding.find_path(from, to)
	if path.is_empty():
		_add_marker(from, START_COLOR)
		status.emit("No path from (%d,%d) to (%d,%d)" % [from.x, from.y, to.x, to.y])
		return
	for cell in path:
		_add_marker(cell, PATH_COLOR)
	_add_marker(from, START_COLOR)
	_add_marker(to, END_COLOR)
	status.emit("Path: %d tiles, cost %s. Click a new start tile." % [path.size(), _pathfinding.path_cost(path)])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_path"):
		set_active(not _is_active)
	elif not _is_active:
		return
	elif event.is_action_pressed("build_cancel"):
		set_active(false)
	elif event is InputEventMouseButton and event.pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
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
		_add_marker(cell, START_COLOR)
		status.emit("Start (%d,%d). Now click the end tile." % [cell.x, cell.y])
	else:
		show_path(_start as Vector2i, cell)
		_start = null


func _add_marker(cell: Vector2i, color: Color) -> void:
	var marker := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var size := _map_view.settings.tile_size * 0.5
	mesh.size = Vector3(size, MARKER_HEIGHT, size)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	marker.mesh = mesh
	marker.position = _map_view.footprint_center(cell, Vector2i.ONE) + Vector3(0, 0.15, 0)
	_markers.add_child(marker)


func _clear_markers() -> void:
	for marker in _markers.get_children():
		marker.queue_free()
