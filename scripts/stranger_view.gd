class_name StrangerView
extends Node3D
## The stranger waiting at a house door, drawn as a settler in their own colour. Clicking them
## (select_building, when no tool uses the mouse) sends `clicked`.

signal clicked

const COLOR := Color(0.62, 0.45, 0.78)

## How close to their feet a click must land, in tiles.
@export var pick_radius_tiles: float = 0.8

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _busy_check: Callable
var _model: UnitModel


func setup(state: GameState, map_view: MapView, camera_rig: CameraController, busy_check: Callable) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_busy_check = busy_check
	state.stranger_changed.connect(refresh)
	refresh()


## True while somebody is drawn.
func is_shown() -> bool:
	return _model != null


func refresh() -> void:
	if _model != null:
		remove_child(_model)
		_model.queue_free()
		_model = null
	if _state.stranger == null:
		return
	_model = UnitModel.create(COLOR, _map_view.settings.tile_size)
	add_child(_model)
	_follow_door()


## A moved house takes the stranger with it.
func _process(_delta: float) -> void:
	if _state != null and _model != null and _state.stranger != null:
		_follow_door()


func _follow_door() -> void:
	_model.position = _map_view.tile_units_to_world(_spot())


func _spot() -> Vector2:
	return Worker.tile_centre(_state.stranger.person.home.entrance_cell())


## True if this ground point is close enough to the stranger to click them.
func is_near(ground_point: Vector3) -> bool:
	return _model != null and _map_view.world_to_tile_units(ground_point).distance_to(_spot()) <= pick_radius_tiles


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("select_building") or _model == null:
		return
	if _busy_check.is_valid() and _busy_check.call():
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit != null and is_near(hit as Vector3):
		get_viewport().set_input_as_handled()
		clicked.emit()
