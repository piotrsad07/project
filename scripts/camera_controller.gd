class_name CameraController
extends Node3D
## Top-down camera rig.
## This node slides along the ground; its child Camera3D sits behind and above
## it, tilted down so it always looks at this node's position.
## Pan: WASD or drag with the middle mouse button. Zoom: mouse wheel.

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

## Distance (metres) at which the glide snaps onto its target and stops.
const FOCUS_SNAP_DISTANCE: float = 0.05

var _is_focusing: bool = false
var _focus_target: Vector3 = Vector3.ZERO
var _zoom: float = 20.0
var _is_dragging: bool = false
var _ground_plane: Plane = Plane(Vector3.UP, 0.0)

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	_zoom = clampf(start_zoom, min_zoom, max_zoom)
	_update_camera_offset()
	_clamp_to_bounds()


func _process(delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector(
		"camera_pan_left", "camera_pan_right", "camera_pan_up", "camera_pan_down")
	if input_dir != Vector2.ZERO:
		cancel_focus()
		position += Vector3(input_dir.x, 0.0, input_dir.y) * pan_speed * delta
		_clamp_to_bounds()
	elif _is_focusing:
		_glide(delta)


## Glides the camera to a ground point (only x and z are used). Any manual
## pan (WASD or middle-mouse drag) stops the glide; zooming does not.
func focus_on(world_point: Vector3) -> void:
	var x: float = clampf(world_point.x, map_bounds.position.x, map_bounds.end.x)
	var z: float = clampf(world_point.z, map_bounds.position.y, map_bounds.end.y)
	_focus_target = Vector3(x, position.y, z)
	_is_focusing = true


## True while the camera is still gliding to a point.
func is_focusing() -> bool:
	return _is_focusing


## Stops gliding where the camera is now.
func cancel_focus() -> void:
	_is_focusing = false


## One frame of the glide, the same speed at any frame rate. Snaps and stops
## when very close to the target.
func _glide(delta: float) -> void:
	var weight: float = 1.0 - exp(-focus_speed * delta)
	position = position.lerp(_focus_target, weight)
	if position.distance_to(_focus_target) <= FOCUS_SNAP_DISTANCE:
		position = _focus_target
		_is_focusing = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _is_dragging:
		_drag(event as InputEventMouseMotion)


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_MIDDLE:
			_is_dragging = event.pressed
			if event.pressed:
				cancel_focus()
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				zoom_by(-zoom_step)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				zoom_by(zoom_step)


## Sets the area the camera may move in and moves it back inside if needed.
func set_map_bounds(bounds: Rect2) -> void:
	map_bounds = bounds
	_clamp_to_bounds()


## Changes the camera distance by `amount` (negative = closer), within limits.
func zoom_by(amount: float) -> void:
	_zoom = clampf(_zoom + amount, min_zoom, max_zoom)
	_update_camera_offset()


## Moves the rig so the ground point under the mouse follows the mouse.
func _drag(event: InputEventMouseMotion) -> void:
	cancel_focus()
	var before: Variant = ground_point_at(event.position - event.relative)
	var after: Variant = ground_point_at(event.position)
	if before == null or after == null:
		return
	position += (before as Vector3) - (after as Vector3)
	_clamp_to_bounds()


## Casts a ray from the camera through a screen position (e.g. the mouse)
## and returns where it hits the ground, or null if it misses.
func ground_point_at(screen_position: Vector2) -> Variant:
	var origin: Vector3 = _camera.project_ray_origin(screen_position)
	var direction: Vector3 = _camera.project_ray_normal(screen_position)
	return _ground_plane.intersects_ray(origin, direction)


## Places the camera behind and above the rig, tilted to look at it.
func _update_camera_offset() -> void:
	var tilt: float = deg_to_rad(tilt_degrees)
	_camera.rotation = Vector3(-tilt, 0.0, 0.0)
	_camera.position = Vector3(0.0, sin(tilt), cos(tilt)) * _zoom


## Keeps the rig's focus point inside the map.
func _clamp_to_bounds() -> void:
	position.x = clampf(position.x, map_bounds.position.x, map_bounds.end.x)
	position.z = clampf(position.z, map_bounds.position.y, map_bounds.end.y)
