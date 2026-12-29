class_name WorkAreaTool
extends Node3D
## Choose a building's work area. With a woodcutter or forester selected, press the "Set work
## area" button (or G, set_work_area), then hold the left mouse button and drag a rectangle on the
## map. The preview is green while the rectangle is allowed and red when it reaches too far. A
## press on an edge or corner of the area shown moves only those sides. Let
## go of the button to apply it (a SetWorkAreaCommand). Right-click or Escape
## (work_area_cancel) leaves the tool.

## Sent with a short sentence about what happened (shown as a message).
signal message(text: String)

const VALID_COLOR := Color(0.2, 1.0, 0.3, 0.35)
const BLOCKED_COLOR := Color(1.0, 0.2, 0.2, 0.35)
## Height of the text above the middle of the rectangle.
const TEXT_HEIGHT := 3.0

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _building: PlacedBuilding
var _active: bool = false
var _dragging: bool = false
var _drag_start: Vector2i
var _drag_end: Vector2i
## The sides being stretched: x -1 left, 1 right; y -1 top, 1 bottom. Zero = draw a new one.
var _grab: Vector2i
var _preview: WorkRadiusView
## Says what is left to harvest in the dragged rectangle.
var _count: FloatingLabel
## Set by Main; without it no count is shown.
var workplaces: WorkplaceSystem


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_preview = WorkRadiusView.new()
	_preview.name = "WorkAreaPreview"
	add_child(_preview)
	_preview.setup(map_view)
	_count = FloatingLabel.new()
	_count.visible = false
	add_child(_count)


## Starts choosing the work area of this building (a finished one with a work radius).
## False if it can't have one.
func start(building: PlacedBuilding) -> bool:
	if building == null or building.is_under_construction() or building.type.work_radius <= 0:
		return false
	_building = building
	_active = true
	_dragging = false
	_show_current()
	return true


## The building's area as a rectangle (a round default area: the square around it).
func current_rect() -> Rect2i:
	if _building == null:
		return Rect2i()
	if _building.has_custom_work_area:
		return _building.work_area
	var cells := _building.work_area_cells()
	if cells.is_empty():
		return Rect2i()
	var rect := Rect2i(cells[0], Vector2i.ONE)
	for cell in cells:
		rect = rect.expand(cell).expand(cell + Vector2i.ONE)
	return rect


## Leaves the tool and hides the preview.
func cancel() -> void:
	_active = false
	_dragging = false
	_building = null
	_hide_preview()


func is_active() -> bool:
	return _active


func is_dragging() -> bool:
	return _dragging


## The rectangle being dragged (both corner tiles included), or an empty one.
func drag_rect() -> Rect2i:
	if not _dragging:
		return Rect2i()
	var from := _drag_start
	var to := _drag_end
	if _grab != Vector2i.ZERO:
		# Stretching: a grabbed side follows the mouse, its opposite stays; other sides stay.
		var area := current_rect()
		var first := area.position
		var last := area.end - Vector2i.ONE
		for axis in 2:
			from[axis] = last[axis] if _grab[axis] < 0 else first[axis]
			if _grab[axis] == 0:
				to[axis] = last[axis]
	var top_left := Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	var bottom_right := Vector2i(maxi(from.x, to.x), maxi(from.y, to.y))
	return Rect2i(top_left, bottom_right - top_left + Vector2i.ONE)


## True if the rectangle being dragged may be applied.
func preview_is_valid() -> bool:
	return _dragging and SetWorkAreaCommand.new(_building, drag_rect()).is_valid(_state)


## The preview's drawing, for tests.
func preview_view() -> WorkRadiusView:
	return _preview


## The corner of the rectangle goes down on this tile.
func begin_drag(cell: Vector2i) -> void:
	if not _active:
		return
	_dragging = true
	_drag_start = cell
	_drag_end = cell
	_grab = _sides_at(cell)
	_update_preview()


## The sides of the area within one tile of the cell (zero away from the edges).
func _sides_at(cell: Vector2i) -> Vector2i:
	var area := current_rect()
	var sides := Vector2i.ZERO
	if not area.grow(1).has_point(cell):
		return sides
	for axis in 2:
		if absi(cell[axis] - area.position[axis]) <= 1:
			sides[axis] = -1
		elif absi(cell[axis] - area.end[axis] + 1) <= 1:
			sides[axis] = 1
	return sides


## The mouse is over this tile while dragging.
func update_drag(cell: Vector2i) -> void:
	if not _dragging or cell == _drag_end:
		return
	_drag_end = cell
	_update_preview()


## The button is let go: applies the rectangle if it is allowed. The tool stays active only
## when the rectangle was refused, so the player can try again.
func finish_drag() -> void:
	if not _dragging:
		return
	var rect := drag_rect()
	var untouched := _grab != Vector2i.ZERO and _drag_end == _drag_start
	_dragging = false
	if untouched:
		_show_current()
		return
	if _state.execute(SetWorkAreaCommand.new(_building, rect)):
		message.emit("Work area set")
		cancel()
		return
	message.emit("Too far from the building (at most %d tiles)" % _building.type.max_work_distance)
	_show_current()


## The count shown above the dragged rectangle ("" when hidden). Used by tests.
func count_text() -> String:
	return _count.text if _count.visible else ""


func _process(_delta: float) -> void:
	if not _dragging:
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit != null:
		update_drag(_map_view.world_to_grid(hit as Vector3))


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("work_area_cancel"):
		cancel()
	elif event.is_action_pressed("work_area_confirm"):
		var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
		if hit != null:
			begin_drag(_map_view.world_to_grid(hit as Vector3))
	elif event.is_action_released("work_area_confirm"):
		finish_drag()
	else:
		return
	get_viewport().set_input_as_handled()


func _update_preview() -> void:
	var color := VALID_COLOR if preview_is_valid() else BLOCKED_COLOR
	_preview.show_rect(drag_rect(), color)
	_show_count()


func _show_count() -> void:
	_count.visible = false
	if workplaces == null:
		return
	var rect := drag_rect()
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	_count.text = WorkAreaCount.line(_building.type, cells, workplaces)
	var middle := rect.position + Vector2i(int(rect.size.x / 2.0), int(rect.size.y / 2.0))
	_count.position = _map_view.ground_transform(middle).origin + Vector3(0, TEXT_HEIGHT, 0)
	_count.visible = _count.text != ""


func _show_current() -> void:
	_count.visible = false
	_preview.show_rect(current_rect(), VALID_COLOR)


func _hide_preview() -> void:
	_preview.hide_area()
	_count.visible = false
