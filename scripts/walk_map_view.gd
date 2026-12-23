class_name WalkMapView
extends Node
## The walking map: colours every tile by how long the walk from the nearest storehouse takes.
## The walk_map action (or the build menu button) switches it on and off. View only: the walk
## lengths come from WalkTimeMap, the drawing is done by the shared MapOverlayView.

const VIEW_ID := &"walk_time"
const DEF_PATH := "res://data/walk_map.tres"
## While it shows, changes on the map are drawn at most this often (seconds)...
const MIN_REFRESH_SECONDS := 3.0
## ...and it is worked out again this often even with no change (paths wear in slowly).
const MAX_REFRESH_SECONDS := 5.0

## Returns true while the key should be ignored.
var blocked: Callable

var _def: WalkMapDef = preload(DEF_PATH)
var _state: GameState
var _overlay: MapOverlayView
var _pathfinding: PathfindingService
var _unit: UnitDef
var _seconds_per_game_hour: float = 1.0
var _changed: bool = false
var _since_refresh: float = 0.0


func setup(state: GameState, overlay: MapOverlayView, pathfinding: PathfindingService, unit: UnitDef,
		seconds_per_game_hour: float) -> void:
	_state = state
	_overlay = overlay
	_pathfinding = pathfinding
	_unit = unit
	_seconds_per_game_hour = seconds_per_game_hour
	_watch_state()


func toggle() -> void:
	if is_showing():
		_overlay.hide_view()
	else:
		_refresh()


func is_showing() -> bool:
	return _overlay != null and _overlay.current_view() == VIEW_ID


func _unhandled_input(event: InputEvent) -> void:
	# Exact match: the same key with Shift belongs to another view.
	if not event.is_action_pressed("walk_map", false, true):
		return
	if _overlay == null or (blocked.is_valid() and blocked.call()):
		return
	toggle()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_showing():
		return
	_since_refresh += delta
	var due := _changed and _since_refresh >= MIN_REFRESH_SECONDS
	if due or _since_refresh >= MAX_REFRESH_SECONDS:
		_refresh()


func _watch_state() -> void:
	_state.building_placed.connect(_mark_changed.unbind(1))
	_state.building_removed.connect(_mark_changed.unbind(1))
	_state.building_moved.connect(_mark_changed.unbind(2))
	_state.construction_finished.connect(_mark_changed.unbind(2))
	_state.site_orders_changed.connect(_mark_changed.unbind(1))
	_state.road_placed.connect(_mark_changed.unbind(2))
	_state.road_removed.connect(_mark_changed.unbind(2))
	_state.tile_changed.connect(_mark_changed.unbind(1))
	_state.world_cell_merged.connect(_mark_changed.unbind(1))


func _mark_changed() -> void:
	_changed = true


## Works the walk lengths out again and shows them.
func _refresh() -> void:
	_changed = false
	_since_refresh = 0.0
	var stores := _state.stockpile.warehouses()
	var cells: Dictionary[Vector2i, Color] = {}
	if stores.is_empty():
		_overlay.show_view(VIEW_ID, cells, [{"color": _def.no_store_color, "text": "No storehouse yet"}])
		return
	var doors: Array[Vector2i] = []
	for store in stores:
		doors.append(store.entrance_cell())
	var costs := WalkTimeMap.compute(_pathfinding, _state.map.rect(), doors)
	# Cost is in grass tiles and move_speed in tiles per second.
	var cost_per_hour := _unit.move_speed * _seconds_per_game_hour
	for cell in costs:
		cells[cell] = _def.color_of(_def.band_of(costs[cell] / cost_per_hour))
	# Redrawing every tile is the slow part on a big map: skip it when nothing moved.
	if _overlay.current_view() == VIEW_ID and not cells.is_empty() and cells == _overlay.shown_cells():
		return
	_overlay.show_view(VIEW_ID, cells, _key())


func _key() -> Array[Dictionary]:
	var key: Array[Dictionary] = []
	for i in _def.band_hours.size():
		key.append({"color": _def.color_of(i), "text": _band_text(_def.band_hours[i])})
	key.append({"color": _def.beyond_color, "text": "longer"})
	return key


func _band_text(hours: float) -> String:
	if is_equal_approx(hours, 0.5):
		return "under half an hour"
	if is_equal_approx(hours, 1.0):
		return "under 1 hour"
	var number := str(int(hours)) if is_equal_approx(hours, roundf(hours)) else String.num(hours, 1)
	return "under %s hours" % number
