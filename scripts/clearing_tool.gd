class_name ClearingTool
extends Node3D
## Clear land mode. Pick Clear land in the build panel, then hold the left mouse button and
## drag a rectangle on the map (a click marks one tile). The trees and stumps inside are marked;
## if all of them are marked already, they are unmarked. Right-click or Escape (clear_cancel)
## leaves the mode. Each drag is a MarkClearingCommand.

## Sent with a short sentence about what happened (shown as a message).
signal message(text: String)

const PREVIEW_COLOR := Color(1.0, 0.6, 0.1, 0.35)

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _active: bool = false
var _dragging: bool = false
var _drag_start: Vector2i
var _drag_end: Vector2i
var _preview: WorkRadiusView


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_preview = WorkRadiusView.new()
	_preview.name = "ClearingPreview"
	add_child(_preview)
	_preview.setup(map_view)


func start() -> void:
	_active = true
	_dragging = false


func cancel() -> void:
	_active = false
	_dragging = false
	_preview.hide_area()


func is_active() -> bool:
	return _active


## The rectangle being dragged (both corner tiles included), or an empty one.
func drag_rect() -> Rect2i:
	if not _dragging:
		return Rect2i()
	var top_left := Vector2i(mini(_drag_start.x, _drag_end.x), mini(_drag_start.y, _drag_end.y))
	var bottom_right := Vector2i(maxi(_drag_start.x, _drag_end.x), maxi(_drag_start.y, _drag_end.y))
	return Rect2i(top_left, bottom_right - top_left + Vector2i.ONE)


## The corner of the rectangle goes down on this tile.
func begin_drag(cell: Vector2i) -> void:
	if not _active:
		return
	_dragging = true
	_drag_start = cell
	_drag_end = cell
	_preview.show_rect(drag_rect(), PREVIEW_COLOR)


## The mouse is over this tile while dragging.
func update_drag(cell: Vector2i) -> void:
	if not _dragging or cell == _drag_end:
		return
	_drag_end = cell
	_preview.show_rect(drag_rect(), PREVIEW_COLOR)


## The button is let go: marks or unmarks what is inside. The mode stays on.
func finish_drag() -> void:
	if not _dragging:
		return
	var command := MarkClearingCommand.new(drag_rect())
	_dragging = false
	_preview.hide_area()
	if not _state.execute(command):
		message.emit("No trees or stumps there")
		return
	var word := "Unmarked" if command.unmarked else "Marked"
	var text := "%s %d %s" % [word, command.count, "tile" if command.count == 1 else "tiles"]
	if command.grove_marked > 0:
		text = "Sacred grove marked for felling. Drag again to take the mark off"
	elif command.grove_skipped > 0:
		text += ". The sacred grove was left alone"
	message.emit(text)


func _process(_delta: float) -> void:
	if not _dragging:
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit != null:
		update_drag(_map_view.world_to_grid(hit as Vector3))


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("clear_cancel"):
		cancel()
	elif event.is_action_pressed("clear_confirm"):
		var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
		if hit != null:
			begin_drag(_map_view.world_to_grid(hit as Vector3))
	elif event.is_action_released("clear_confirm"):
		finish_drag()
	else:
		return
	get_viewport().set_input_as_handled()
