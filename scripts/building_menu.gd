class_name BuildingMenu
extends Node
## Right-click (building_menu) on a building or site selects it and opens a menu at the mouse
## with the building panel's actions. A choice presses the panel's own button, so the two
## always match. Anything else (empty ground) is left for the selectors to deselect.

## Panel buttons that sit among its rows rather than in the button bar.
const ROW_ACTIONS: Array[String] = ["AutoAssign", "CopySettings"]

var popup := PopupMenu.new()

var _panel: BuildingPanel
var _selector: BuildingSelector
var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _busy_check: Callable
## The panel button names behind the menu items, in order.
var _names: Array[String] = []
var _building: PlacedBuilding


func setup(panel: BuildingPanel, selector: BuildingSelector, state: GameState, map_view: MapView,
		camera_rig: CameraController, busy_check: Callable) -> void:
	_panel = panel
	_selector = selector
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_busy_check = busy_check
	add_child(popup)
	popup.index_pressed.connect(choose)


## Selects the building on this tile and fills the menu. False if there is no building there.
func open_at(cell: Vector2i) -> bool:
	var building := _state.building_at(cell)
	if building == null or building.type.is_pile:
		return false
	_selector.select_cell(cell)
	_building = building
	_fill()
	return popup.item_count > 0


## Presses the panel button behind this menu item.
func choose(index: int) -> void:
	if _panel.shown_building() != _building:
		return   # it burned down or another was selected while the menu was open
	var item := _panel.button(_names[index])
	if item != null and not item.disabled:
		item.pressed.emit()


func _fill() -> void:
	popup.clear()
	popup.reset_size()
	_names.clear()
	for item in _panel.action_buttons(ROW_ACTIONS):
		popup.add_item(item.text)
		popup.set_item_disabled(popup.item_count - 1, item.disabled)
		popup.set_item_tooltip(popup.item_count - 1, item.tooltip_text)
		_names.append(String(item.name))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("building_menu") or _busy_check.call():
		return
	var mouse := (event as InputEventMouse).position
	var hit: Variant = _camera_rig.ground_point_at(mouse)
	if hit != null and open_at(_map_view.world_to_grid(hit as Vector3)):
		popup.popup(Rect2i(Vector2i(mouse), Vector2i.ZERO))
		get_viewport().set_input_as_handled()
