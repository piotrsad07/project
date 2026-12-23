class_name BoxSelector
extends Node
## Holding the left button (select_building) and dragging draws a box; letting go reports the
## visible settlers inside it. It works in screen space, so any camera angle and hills are fine.
## A press without a drag is left to the settler and building selectors.

## The mouse has moved far enough that this is a box, not a click.
signal drag_started
## The box was let go; these settlers are inside it (maybe none).
signal boxed(workers: Array[Worker])
## The button was let go without dragging.
signal clicked

## How far the mouse must move (screen pixels) before a press becomes a box.
@export var drag_threshold: float = 8.0
## Height above a settler's feet that must be inside the box, in tiles (the middle of the body).
@export var body_height_tiles: float = 0.4

var _system: WorkerSystem
var _map_view: MapView
## Asked before a box starts: true while another tool uses the mouse.
var _busy_check: Callable
var _box := SelectionBox.new()
var _pressed := false
var _dragging := false
var _from := Vector2.ZERO


func setup(system: WorkerSystem, map_view: MapView, busy_check: Callable) -> void:
	_system = system
	_map_view = map_view
	_busy_check = busy_check
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_box)


func is_dragging() -> bool:
	return _dragging


## The visible settlers whose body is inside this screen rectangle.
func workers_in(rect: Rect2) -> Array[Worker]:
	var result: Array[Worker] = []
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return result
	var lift := Vector3(0.0, body_height_tiles * _map_view.settings.tile_size, 0.0)
	for worker in _system.workers:
		if worker.is_indoors():
			continue
		var at := _map_view.tile_units_to_world(worker.walker.position) + lift
		if not camera.is_position_behind(at) and rect.has_point(camera.unproject_position(at)):
			result.append(worker)
	return result


func cancel() -> void:
	_pressed = false
	_dragging = false
	_box.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel()   # the button may be let go in another window


## The press comes here only if no panel took it; it is not marked as handled.
func _unhandled_input(event: InputEvent) -> void:
	if _dragging and event.is_action_pressed("select_cancel"):
		cancel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("select_building") and not _busy_check.call():
		_pressed = true
		_from = (event as InputEventMouse).position


## Motion and release are read before the panels, so a box can end on top of one.
func _input(event: InputEvent) -> void:
	if not _pressed:
		return
	if _busy_check.call():
		cancel()
		return
	if event is InputEventMouseMotion:
		var to := (event as InputEventMouseMotion).position
		if not _dragging and _from.distance_to(to) >= drag_threshold:
			_dragging = true
			drag_started.emit()
		if _dragging:
			_box.show_rect(Rect2(_from, to - _from).abs())
	elif event.is_action_released("select_building"):
		var was_dragging := _dragging
		var rect := Rect2(_from, (event as InputEventMouse).position - _from).abs()
		cancel()
		if was_dragging:
			boxed.emit(workers_in(rect))
			get_viewport().set_input_as_handled()
		else:
			clicked.emit()
