class_name DemolishBox
extends Node3D
## The box dragged in demolish mode. It works in screen space like the settler box: a building
## is caught when its middle is inside, and it turns red. A press without a drag is a click.

## The mouse has moved far enough that this is a box, not a click.
signal drag_started
## The button was let go without dragging.
signal clicked
## The box was let go; these buildings and sites are inside it (maybe none).
signal boxed(buildings: Array[PlacedBuilding])

## How far the mouse must move (screen pixels) before a press becomes a box.
@export var drag_threshold: float = 8.0

## The highlight is a little bigger than the building so the two don't flicker.
const HIGHLIGHT_MARGIN := 1.04

## Optional: (buildings) -> one Material per building (null = no mark). Without it all are one colour.
var materials_for: Callable

var _state: GameState
var _map_view: MapView
var _material: Material
var _rect_view := SelectionBox.new()
var _marks: Array[MeshInstance3D] = []
var _pressed := false
var _dragging := false
var _from := Vector2.ZERO
var _to := Vector2.ZERO


func setup(state: GameState, map_view: MapView, material: Material) -> void:
	_state = state
	_map_view = map_view
	_material = material
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_rect_view)


func press(at: Vector2) -> void:
	cancel()
	_pressed = true
	_from = at
	_to = at


func is_dragging() -> bool:
	return _dragging


func cancel() -> void:
	if _dragging:
		unmark()
	_pressed = false
	_dragging = false
	_rect_view.visible = false


## The buildings and sites (not piles) whose middle is inside this screen rectangle.
func buildings_in(rect: Rect2) -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return result
	for building in _state.buildings:
		if building.type.is_pile or building.upgrade_of != null:
			continue
		var at := _middle(building)
		if not camera.is_position_behind(at) and rect.has_point(camera.unproject_position(at)):
			result.append(building)
	return result


## Turns these buildings red (and only these).
func mark(buildings: Array[PlacedBuilding]) -> void:
	while _marks.size() < buildings.size():
		var mesh := MeshInstance3D.new()
		add_child(mesh)
		_marks.append(mesh)
	var tile := _map_view.settings.tile_size
	var materials: Array = materials_for.call(buildings) if materials_for.is_valid() else []
	for i in _marks.size():
		_marks[i].visible = i < buildings.size()
		if not _marks[i].visible:
			continue
		var building := buildings[i]
		if not materials.is_empty():
			_marks[i].material_override = materials[i]
			_marks[i].visible = materials[i] != null
		# Marks are refreshed every frame of a drag: build a mesh only when the building changes.
		if _marks[i].get_meta(&"building", null) == building:
			continue
		_marks[i].set_meta(&"building", building)
		var box := BoxMesh.new()
		box.size = Vector3(building.size().x * tile, building.type.height, building.size().y * tile) * HIGHLIGHT_MARGIN
		box.material = _material
		_marks[i].mesh = box
		_marks[i].position = _middle(building)


func unmark() -> void:
	mark([] as Array[PlacedBuilding])


## How many buildings are red. Used by tests.
func mark_count() -> int:
	return _marks.filter(func(mesh: MeshInstance3D) -> bool: return mesh.visible).size()


func _middle(building: PlacedBuilding) -> Vector3:
	return _map_view.footprint_center(building.grid_position, building.size()) \
			+ Vector3(0.0, building.type.height / 2.0, 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel()   # the button may be let go in another window


## The camera can move under a still mouse, so what is red is kept up to date.
func _process(_delta: float) -> void:
	if _dragging:
		mark(buildings_in(Rect2(_from, _to - _from).abs()))


## Motion and release are read before the panels, so a box can end on top of one.
func _input(event: InputEvent) -> void:
	if not _pressed:
		return
	if event is InputEventMouseMotion:
		_drag_to((event as InputEventMouseMotion).position)
	elif event.is_action_released("demolish_confirm"):
		var was_dragging := _dragging
		var rect := Rect2(_from, (event as InputEventMouse).position - _from).abs()
		cancel()
		if was_dragging:
			boxed.emit(buildings_in(rect))
		else:
			clicked.emit()
		get_viewport().set_input_as_handled()


func _drag_to(to: Vector2) -> void:
	_to = to
	if not _dragging and _from.distance_to(to) >= drag_threshold:
		_dragging = true
		drag_started.emit()
	if _dragging:
		var rect := Rect2(_from, to - _from).abs()
		_rect_view.show_rect(rect)
		mark(buildings_in(rect))
