class_name FieldTool
extends Node3D
## Add or remove farm fields. With a farmhouse selected, press "Add field" (F) or "Remove field"
## (Shift+F), then hold the left mouse button and drag a rectangle on the map. In ADD mode the
## tiles that would become fields are green, and the whole rectangle is red if it reaches too far.
## In REMOVE mode the farmhouse's field tiles inside the rectangle are red. Let go of the button
## to apply it (a PlaceFieldCommand or RemoveFieldCommand). Right-click or Escape (field_cancel)
## leaves the tool.

## Sent with a short sentence about what happened (shown as a message).
signal message(text: String)

enum Mode { ADD, REMOVE }

const ADD_COLOR := Color(0.2, 1.0, 0.3, 0.4)
const BLOCKED_COLOR := Color(1.0, 0.2, 0.2, 0.35)
const REMOVE_COLOR := Color(1.0, 0.45, 0.2, 0.45)
## Height above the ground, so the tint doesn't flicker against the grass.
const LIFT := 0.04

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _building: PlacedBuilding
var _mode: Mode = Mode.ADD
var _active: bool = false
var _dragging: bool = false
var _drag_start: Vector2i
var _drag_end: Vector2i
var _tiles: MultiMeshInstance3D
var _material: StandardMaterial3D
var _shown_cells: Array[Vector2i] = []
var _aids: PlacementAids


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_make_preview()
	_aids = PlacementAids.new()
	_aids.name = "PlacementAids"
	add_child(_aids)
	_aids.setup(state, map_view)


## The grove ring. Used by tests.
func aids() -> PlacementAids:
	return _aids


## Starts the tool for this farmhouse (a finished building that can have fields). False if not.
func start(building: PlacedBuilding, tool_mode: Mode) -> bool:
	if building == null or building.is_under_construction() or building.type.max_field_distance <= 0:
		return false
	_building = building
	_mode = tool_mode
	_active = true
	_dragging = false
	_hide_preview()
	if _mode == Mode.ADD:
		_aids.show_grove()
	return true


## Leaves the tool and hides the preview.
func cancel() -> void:
	_active = false
	_dragging = false
	_building = null
	_hide_preview()
	if _aids != null:
		_aids.hide_all()


func is_active() -> bool:
	return _active


func is_dragging() -> bool:
	return _dragging


func mode() -> Mode:
	return _mode


## The rectangle being dragged (both corner tiles included), or an empty one.
func drag_rect() -> Rect2i:
	if not _dragging:
		return Rect2i()
	var top_left := Vector2i(mini(_drag_start.x, _drag_end.x), mini(_drag_start.y, _drag_end.y))
	var bottom_right := Vector2i(maxi(_drag_start.x, _drag_end.x), maxi(_drag_start.y, _drag_end.y))
	return Rect2i(top_left, bottom_right - top_left + Vector2i.ONE)


## True if the rectangle being dragged may be applied.
func preview_is_valid() -> bool:
	return _dragging and _command_for(drag_rect()).is_valid(_state)


## The tiles tinted right now (0 when hidden). For tests.
func shown_tile_count() -> int:
	return _shown_cells.size() if _tiles.visible else 0


## The colour of the tint right now. For tests.
func tint() -> Color:
	return _material.albedo_color


## The pattern on the tint right now (see PreviewStyle). For tests.
func pattern() -> PreviewStyle.Pattern:
	return PreviewStyle.pattern_of(_material)


## The corner of the rectangle goes down on this tile.
func begin_drag(cell: Vector2i) -> void:
	if not _active:
		return
	_dragging = true
	_drag_start = cell
	_drag_end = cell
	_update_preview()


## The mouse is over this tile while dragging.
func update_drag(cell: Vector2i) -> void:
	if not _dragging or cell == _drag_end:
		return
	_drag_end = cell
	_update_preview()


## The button is let go: applies the rectangle if it is allowed. The tool ends on success and
## stays on when the rectangle was refused, so the player can try again.
func finish_drag() -> void:
	if not _dragging:
		return
	var rect := drag_rect()
	_dragging = false
	var disturbs := _mode == Mode.ADD and _state.grove.would_disturb(_state.fields.cells_to_add(_building, rect))
	var command := _command_for(rect)
	if _state.execute(command):
		var done := "Fields removed" if _mode == Mode.REMOVE else "Field added"
		message.emit(done + (". This disturbs the sacred grove" if disturbs else ""))
		cancel()
		return
	message.emit(_refusal_text(rect))
	_hide_preview()


func _command_for(rect: Rect2i) -> Command:
	if _mode == Mode.REMOVE:
		return RemoveFieldCommand.new(_building, rect)
	return PlaceFieldCommand.new(_building, rect)


func _refusal_text(rect: Rect2i) -> String:
	if _mode == Mode.REMOVE:
		return "No fields of this farmhouse there"
	if not _state.fields.is_rect_in_reach(_building, rect):
		return "Too far from the %s (at most %d tiles)" % [
				_building.type.display_name.to_lower(), _building.type.max_field_distance]
	var cells := _state.fields.cells_to_add(_building, rect).size()
	var have := _state.fields.cells_of(_building).size()
	if have + cells > _building.type.max_field_tiles:
		return "Too many tiles: the %s can have %d (has %d, this adds %d)" % [
				_building.type.display_name.to_lower(), _building.type.max_field_tiles, have, cells]
	return "Can't make fields there"


func _process(_delta: float) -> void:
	if not _dragging:
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit != null:
		update_drag(_map_view.world_to_grid(hit as Vector3))


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("field_cancel"):
		cancel()
	elif event.is_action_pressed("field_confirm"):
		var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
		if hit != null:
			begin_drag(_map_view.world_to_grid(hit as Vector3))
	elif event.is_action_released("field_confirm"):
		finish_drag()
	else:
		return
	get_viewport().set_input_as_handled()


func _update_preview() -> void:
	var rect := drag_rect()
	if not preview_is_valid():
		_show_cells(_rect_cells(rect), BLOCKED_COLOR)
	elif _mode == Mode.REMOVE:
		_show_cells(_own_cells_in(rect), REMOVE_COLOR)
	else:
		_show_cells(_state.fields.cells_to_add(_building, rect), ADD_COLOR)


func _own_cells_in(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in _state.fields.cells_of(_building):
		if rect.has_point(cell):
			cells.append(cell)
	return cells


func _rect_cells(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	return cells


func _make_preview() -> void:
	var t := _map_view.settings.tile_size
	var plane := PlaneMesh.new()
	plane.size = Vector2(t * 0.96, t * 0.96)
	_material = StandardMaterial3D.new()
	_material.albedo_color = ADD_COLOR
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plane.material = _material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = plane
	_tiles = MultiMeshInstance3D.new()
	_tiles.name = "FieldPreviewTiles"
	_tiles.multimesh = multimesh
	_tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tiles)
	_hide_preview()


func _show_cells(cells: Array[Vector2i], color: Color) -> void:
	_material.albedo_color = color
	PreviewStyle.set_pattern(_material,
			PreviewStyle.Pattern.STRIPES if color == BLOCKED_COLOR else PreviewStyle.Pattern.PLAIN)
	_shown_cells = cells
	var multimesh := _tiles.multimesh
	multimesh.instance_count = cells.size()
	for i in cells.size():
		multimesh.set_instance_transform(i, _map_view.ground_transform(cells[i]).translated(Vector3(0, LIFT, 0)))
	_tiles.visible = true


func _hide_preview() -> void:
	_tiles.visible = false
	_shown_cells = []
