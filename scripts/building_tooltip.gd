class_name BuildingTooltip
extends PanelContainer
## Rest the mouse on a building and a small card says what it is doing. View only.

## How long the mouse has to rest on a building before the card shows.
@export var delay_seconds: float = 0.4
## Where the card sits from the mouse, and how often its numbers are refreshed.
@export var offset: Vector2 = Vector2(18, 20)
@export var refresh_seconds: float = 0.5

var _state: GameState
var _system: WorkerSystem
var _map_view: MapView
var _camera_rig: CameraController
## True while a tool, a menu or photo mode has the mouse.
var _busy_check: Callable
var _label: Label
var _building: PlacedBuilding
var _rested := 0.0
var _since_refresh := 0.0


func setup(state: GameState, system: WorkerSystem, map_view: MapView, camera_rig: CameraController,
		busy_check: Callable) -> void:
	_state = state
	_system = system
	_map_view = map_view
	_camera_rig = camera_rig
	_busy_check = busy_check
	theme_type_variation = &"TooltipPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.theme_type_variation = &"TooltipLabel"
	add_child(_label)
	hide()


func _process(delta: float) -> void:
	var mouse := get_viewport().get_mouse_position()
	var building: PlacedBuilding = null
	if get_viewport().gui_get_hovered_control() == null and not Input.is_anything_pressed() \
			and not _busy_check.call():
		var hit: Variant = _camera_rig.ground_point_at(mouse)
		if hit != null:
			building = _state.building_at(_map_view.world_to_grid(hit as Vector3))
	rest_on(building, delta)
	if visible:
		var room := get_viewport_rect().size - size
		position = (mouse + offset).clamp(Vector2.ZERO, room.max(Vector2.ZERO))


## The building under the mouse this frame (null = none) and the time since the last frame.
func rest_on(building: PlacedBuilding, delta: float) -> void:
	if building != null and building.type.is_pile:
		building = null
	if building != _building:
		_building = building
		_rested = 0.0
		hide()
	if _building == null:
		return
	_rested += delta
	_since_refresh += delta
	if _rested >= delay_seconds and (not visible or _since_refresh >= refresh_seconds):
		_since_refresh = 0.0
		_label.text = "\n".join(BuildingTooltipText.lines(_state, _system, _building))
		reset_size()
		show()


## What the card says now ("" when hidden). Used by tests.
func shown_text() -> String:
	return _label.text if visible else ""
