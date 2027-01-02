class_name CameraController
extends Node3D
## Top-down camera rig.
## This node slides along the ground; its child Camera3D sits behind and above
## it, tilted down so it always looks at this node's position.
## Pan: WASD, the mouse at the screen edge, or drag with the middle mouse button.
## Zoom: mouse wheel. Turn: `,` and `.` in quarter steps (the whole rig turns).
## It can also glide to a point (focus_on) or stay on a moving one (follow).

## How fast WASD moves the camera, in metres per second.
@export var pan_speed: float = 20.0
## How steeply the camera looks down (90 = straight down).
@export_range(10.0, 90.0) var tilt_degrees: float = 55.0
## Closest the camera may get to the ground point it looks at.
@export var min_zoom: float = 8.0
## Furthest the camera may get from the ground point it looks at.
@export var max_zoom: float = 40.0
## Distance the camera starts at.
@export var start_zoom: float = 20.0
## How much one wheel click changes the distance.
@export var zoom_step: float = 2.0
## Area (on the ground, X and Z) the camera's focus point must stay inside.
@export var map_bounds: Rect2 = Rect2(-50.0, -50.0, 100.0, 100.0)

## How quickly the camera glides to a point; higher = faster.
@export var focus_speed: float = 6.0

## How quickly a quarter turn settles; higher = faster.
@export var turn_speed: float = 10.0
## How close (screen pixels) the mouse must be to the window edge to move the camera.
@export var edge_margin: float = 8.0

## How many places the back key (camera_back) remembers.
@export var back_steps: int = 10
## A jump shorter than this (metres) is not worth coming back from.
@export var back_min_distance: float = 1.0

## Turns (radians) closer than this snap onto the target.
const TURN_SNAP: float = 0.002
## Distance (metres) at which the glide snaps onto its target and stops.
const FOCUS_SNAP_DISTANCE: float = 0.05

var _is_focusing: bool = false
## Views left behind by jumps, newest last: [ground point, quarter turns, distance].
var _back: Array[Array] = []
var _focus_target: Vector3 = Vector3.ZERO
## Returns the world point to stay on, asked every frame (unset = not following).
var _follow_target: Callable
## The player's "move at the screen edge" setting. Off until Main reads the settings.
var edge_scroll_enabled: bool = false
## True while something else is dragging with the mouse, so the edge must not move (unset = no).
var edge_held: Callable
var _mouse_inside: bool = false
## Which way the camera faces, in quarter turns to the left of the starting view (0 to 3).
var _quarter_turns: int = 0
## The distance a camera spot is gliding to; zero or less = not gliding.
var _zoom_target: float = 0.0
var _zoom: float = 20.0
var _is_dragging: bool = false
var _ground_plane: Plane = Plane(Vector3.UP, 0.0)
## Takes a world position and returns the height of the ground there (unset = flat).
var ground_height: Callable
## How many times a mouse ray is moved onto the height it hit; gentle hills settle quickly.
const HEIGHT_STEPS := 6

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_zoom = clampf(start_zoom, min_zoom, max_zoom)
	_update_camera_offset()
	_clamp_to_bounds()


func _process(delta: float) -> void:
	_glide_turn(delta)
	_glide_zoom(delta)
	var input_dir: Vector2 = Input.get_vector(
		"camera_pan_left", "camera_pan_right", "camera_pan_up", "camera_pan_down")
	if get_viewport().gui_get_focus_owner() is LineEdit:
		input_dir = Vector2.ZERO   # the keys are typing a name
	if input_dir == Vector2.ZERO:
		input_dir = _edge_input()
	if input_dir != Vector2.ZERO:
		pan(input_dir, delta)
		return
	if _follow_target.is_valid():
		_set_focus_target(_follow_target.call() as Vector3)
	if _is_focusing:
		_glide(delta)


## Moves by a screen direction (x right, y down) for one frame, whichever way the camera faces.
func pan(screen_direction: Vector2, delta: float) -> void:
	cancel_focus()
	var move := Vector3(screen_direction.x, 0.0, screen_direction.y).rotated(Vector3.UP, rotation.y)
	position += move * pan_speed * delta
	_clamp_to_bounds()


## Turns the view by quarter steps: positive = left, negative = right.
func turn(steps: int) -> void:
	_quarter_turns = posmod(_quarter_turns + steps, 4)


func quarter_turns() -> int:
	return _quarter_turns


func zoom() -> float:
	return _zoom


## Glides back to a remembered view: a ground point, a facing and a distance.
func show_view(world_point: Vector3, turns: int, distance: float) -> void:
	focus_on(world_point)
	_quarter_turns = posmod(turns, 4)
	_zoom_target = clampf(distance, min_zoom, max_zoom)


## The screen direction the mouse pushes in at this position: zero away from the edges.
static func edge_direction(mouse: Vector2, screen_size: Vector2, margin: float) -> Vector2:
	var direction := Vector2.ZERO
	if mouse.x <= margin:
		direction.x = -1.0
	elif mouse.x >= screen_size.x - margin:
		direction.x = 1.0
	if mouse.y <= margin:
		direction.y = -1.0
	elif mouse.y >= screen_size.y - margin:
		direction.y = 1.0
	return direction.normalized()


## Nothing while switched off, dragging (the map or a box), outside the window or over a button or panel.
func _edge_input() -> Vector2:
	if not edge_scroll_enabled or not _mouse_inside or _is_dragging \
			or (edge_held.is_valid() and edge_held.call()) \
			or get_viewport().gui_get_hovered_control() != null:
		return Vector2.ZERO
	return edge_direction(get_viewport().get_mouse_position(),
			get_viewport().get_visible_rect().size, edge_margin)


func _glide_turn(delta: float) -> void:
	var target: float = _quarter_turns * PI / 2.0
	if is_equal_approx(rotation.y, target):
		return
	rotation.y = lerp_angle(rotation.y, target, 1.0 - exp(-turn_speed * delta))
	if absf(angle_difference(rotation.y, target)) <= TURN_SNAP:
		rotation.y = target


func _glide_zoom(delta: float) -> void:
	if _zoom_target <= 0.0:
		return
	_zoom = lerpf(_zoom, _zoom_target, 1.0 - exp(-focus_speed * delta))
	if absf(_zoom - _zoom_target) <= FOCUS_SNAP_DISTANCE:
		_zoom = _zoom_target
		_zoom_target = 0.0
	_update_camera_offset()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_inside = false
	elif what == NOTIFICATION_WM_MOUSE_ENTER:
		_mouse_inside = true


## Glides the camera to a ground point (only x and z are used). Any manual
## pan (WASD or middle-mouse drag) stops the glide; zooming does not.
func focus_on(world_point: Vector3, remember := true) -> void:
	if remember:   # a minimap drag only remembers where it started
		_remember(world_point)
	_follow_target = Callable()
	_set_focus_target(world_point)


## Stays on a moving point until the player pans or focus_on picks another place.
## `target` takes nothing and returns a world position. Zooming does not stop it.
func follow(target: Callable) -> void:
	_remember(target.call() as Vector3)
	_follow_target = target
	_set_focus_target(target.call() as Vector3)


## Glides back to the view before the last jump. False if there is none.
func go_back() -> bool:
	if _back.is_empty():
		return false
	var view: Array = _back.pop_back()
	_follow_target = Callable()
	_set_focus_target(view[0] as Vector3)
	_quarter_turns = view[1]
	_zoom_target = view[2]
	return true


## Keeps the view a jump leaves. During a glide that is where it was heading.
func _remember(destination: Vector3) -> void:
	var from := _focus_target if _is_focusing and not is_following() else position
	if Vector2(from.x - destination.x, from.z - destination.z).length() < back_min_distance:
		return
	_back.append([from, _quarter_turns, _zoom])
	if _back.size() > back_steps:
		_back.pop_front()


func is_following() -> bool:
	return _follow_target.is_valid()


func _set_focus_target(world_point: Vector3) -> void:
	var x: float = clampf(world_point.x, map_bounds.position.x, map_bounds.end.x)
	var z: float = clampf(world_point.z, map_bounds.position.y, map_bounds.end.y)
	_focus_target = Vector3(x, position.y, z)
	_is_focusing = true


## True while the camera is still gliding to a point.
func is_focusing() -> bool:
	return _is_focusing


## Stops gliding and following where the camera is now.
func cancel_focus() -> void:
	_is_focusing = false
	_follow_target = Callable()


## One frame of the glide, the same speed at any frame rate. Snaps and stops
## when very close to the target.
func _glide(delta: float) -> void:
	var weight: float = 1.0 - exp(-focus_speed * delta)
	position = position.lerp(_focus_target, weight)
	if position.distance_to(_focus_target) <= FOCUS_SNAP_DISTANCE:
		position = _focus_target
		_is_focusing = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_inside = true
		if _is_dragging:
			_drag(event as InputEventMouseMotion)
	else:
		_handle_button(event)


func _handle_button(event: InputEvent) -> void:
	if event.is_action_pressed("camera_drag"):
		_is_dragging = true
		cancel_focus()
	elif event.is_action_released("camera_drag"):
		_is_dragging = false
	elif event.is_action_pressed("camera_zoom_in") and not _wheel_over_interface(event):
		zoom_by(-zoom_step)
	elif event.is_action_pressed("camera_zoom_out") and not _wheel_over_interface(event):
		zoom_by(zoom_step)
	elif event.is_action_pressed("camera_turn_left") and is_processing():
		turn(1)
	elif event.is_action_pressed("camera_turn_right") and is_processing():
		turn(-1)


## Panels hand the mouse wheel on to the map; it must not zoom while the mouse is on one.
func _wheel_over_interface(event: InputEvent) -> bool:
	return event is InputEventMouseButton and get_viewport().gui_get_hovered_control() != null


## Sets the area the camera may move in and moves it back inside if needed.
func set_map_bounds(bounds: Rect2) -> void:
	map_bounds = bounds
	_clamp_to_bounds()


## Changes the camera distance by `amount` (negative = closer), within limits.
func zoom_by(amount: float) -> void:
	_zoom_target = 0.0
	_zoom = clampf(_zoom + amount, min_zoom, max_zoom)
	_update_camera_offset()


## Moves the rig so the ground point under the mouse follows the mouse.
func _drag(event: InputEventMouseMotion) -> void:
	cancel_focus()
	# On the flat plane, so dragging doesn't jerk when the mouse crosses a hill.
	var before: Variant = _plane_point_at(event.position - event.relative, _ground_plane)
	var after: Variant = _plane_point_at(event.position, _ground_plane)
	if before == null or after == null:
		return
	position += (before as Vector3) - (after as Vector3)
	_clamp_to_bounds()


## Casts a ray from the camera through a screen position (e.g. the mouse)
## and returns where it hits the ground, or null if it misses.
func ground_point_at(screen_position: Vector2) -> Variant:
	var hit: Variant = _plane_point_at(screen_position, _ground_plane)
	if hit == null or not ground_height.is_valid():
		return hit
	var height := 0.0
	for step in HEIGHT_STEPS:
		height = lerpf(height, ground_height.call(hit) as float, 0.7)
		var next: Variant = _plane_point_at(screen_position, Plane(Vector3.UP, height))
		if next == null:
			break
		hit = next
	return hit


func _plane_point_at(screen_position: Vector2, plane: Plane) -> Variant:
	var origin: Vector3 = _camera.project_ray_origin(screen_position)
	var direction: Vector3 = _camera.project_ray_normal(screen_position)
	return plane.intersects_ray(origin, direction)


## Places the camera behind and above the rig, tilted to look at it.
func _update_camera_offset() -> void:
	var tilt: float = deg_to_rad(tilt_degrees)
	_camera.rotation = Vector3(-tilt, 0.0, 0.0)
	_camera.position = Vector3(0.0, sin(tilt), cos(tilt)) * _zoom


## Keeps the rig's focus point inside the map.
func _clamp_to_bounds() -> void:
	position.x = clampf(position.x, map_bounds.position.x, map_bounds.end.x)
	position.z = clampf(position.z, map_bounds.position.y, map_bounds.end.y)
