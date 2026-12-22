class_name BuildingSelector
extends Node3D
## Click a building or construction site (when no other tool is in use) to select it. A selected building
## with a work radius (woodcutter) shows it as tinted tiles. Right-click or Escape
## (select_cancel) deselects; clicking empty ground deselects too. Left click is select_building.

## Sent when the selection changes (null = nothing selected).
signal selection_changed(building: PlacedBuilding)

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
## Asked before each click: true while another tool (placing, demolishing...) uses the mouse.
var _busy_check: Callable
var _selected: PlacedBuilding
var _radius: WorkRadiusView


func setup(state: GameState, map_view: MapView, camera_rig: CameraController, busy_check: Callable = Callable()) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_busy_check = busy_check
	_radius = WorkRadiusView.new()
	_radius.name = "SelectedWorkRadius"
	add_child(_radius)
	_radius.setup(map_view)
	state.building_removed.connect(_on_building_removed)
	state.work_area_changed.connect(_on_work_area_changed)
	state.building_moved.connect(func(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
		_on_work_area_changed(building))


## The selected building, or null.
func selected() -> PlacedBuilding:
	return _selected


## The view drawing the selected building's work radius. Used by tests.
func radius_view() -> WorkRadiusView:
	return _radius


## Selects the building or construction site on this tile (not piles). Empty ground or
## anything else deselects. True if a building was selected.
func select_cell(cell: Vector2i) -> bool:
	var building := _state.building_at(cell)
	if building == null or building.type.is_pile:
		deselect()
		return false
	_selected = building
	_radius.show_building_area(building)
	selection_changed.emit(building)
	return true


func deselect() -> void:
	if _selected == null:
		return
	_selected = null
	_radius.hide_area()
	selection_changed.emit(null)


func _unhandled_input(event: InputEvent) -> void:
	if _busy_check.is_valid() and _busy_check.call():
		return
	if event.is_action_pressed("select_cancel") and _selected != null:
		deselect()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("select_building"):
		var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
		if hit != null and select_cell(_map_view.world_to_grid(hit as Vector3)):
			get_viewport().set_input_as_handled()


## Redraws the selected building's area (the chosen rectangle replaces the circle).
func show_selected_area() -> void:
	if _selected != null:
		_radius.show_building_area(_selected)


func _on_work_area_changed(building: PlacedBuilding) -> void:
	if building == _selected:
		show_selected_area()


func _on_building_removed(building: PlacedBuilding) -> void:
	if building == _selected:
		deselect()
