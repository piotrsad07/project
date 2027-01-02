class_name RoadOfferView
extends Node3D
## After a building is placed, shows a dotted road from its door to the nearest road, with a
## button to lay it. Nothing is laid or paid until the player accepts (button or the
## accept_road_offer action). Settings are in GameRulesDef ("Offered road").

## Sent with a short sentence about what happened (shown as a message).
signal message(text: String)

## Returns true while the accept key belongs to something else (a scroll or the menu).
var blocked: Callable

## Real seconds between looking for the path again.
const RECHECK_SECONDS := 0.25
## Height of the dotted tiles above the ground.
const LIFT := 0.08
## Share of a tile the dotted square covers.
const TILE_SHARE := 0.9
const TILE_ALPHA := 0.75

var _state: GameState
var _map_view: MapView
var _button: Button
## The building the offer is for (null = no offer running).
var _site: PlacedBuilding
## The last building an offer was started for, so it isn't offered twice.
var _last_site: PlacedBuilding
var _cells: Array[Vector2i] = []
var _tiles: Array[MeshInstance3D] = []
var _mesh: PlaneMesh
var _left := 0.0
var _until_recheck := 0.0


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view
	_add_button()
	state.history.changed.connect(_on_history_changed)
	state.building_removed.connect(_on_building_removed)


## The tiles offered right now (empty when there is no offer).
func offered_cells() -> Array[Vector2i]:
	return _cells.duplicate()


## Lays the offered road and pays for it. False if there is no offer or it can't be paid.
func accept() -> bool:
	_recheck()
	if _cells.is_empty():
		return false
	var command := PlaceOfferedRoadCommand.new(_state.rules.offered_road, _cells.duplicate())
	if not _state.execute(command):
		message.emit("Not enough for the road")
		return false
	message.emit("Road laid")
	return true


func _add_button() -> void:
	var layer := CanvasLayer.new()
	layer.name = "RoadOfferLayer"
	layer.layer = 0   # under the panels, scrolls and pause menu
	add_child(layer)
	_button = Button.new()
	_button.name = "RoadOfferButton"
	_button.focus_mode = Control.FOCUS_NONE
	_button.visible = false
	_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_button.offset_top = -156.0
	_button.offset_bottom = -120.0
	_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_button.pressed.connect(accept)
	layer.add_child(_button)


func _on_history_changed() -> void:
	var site := _state.history.placed_site()
	if site != null and site == _site:
		return
	_end_offer()
	if site == null or site == _last_site or not _wants_road(site):
		return
	_site = site
	_last_site = site
	_left = _state.rules.offered_road_seconds
	_recheck()


func _wants_road(site: PlacedBuilding) -> bool:
	return _state.rules.offered_road != null and site.type.solid and not site.type.is_pile


func _on_building_removed(building: PlacedBuilding) -> void:
	if building == _site:
		_end_offer()


func _process(delta: float) -> void:
	if _site == null:
		return
	_left -= delta
	if _left <= 0.0:
		_end_offer()
		return
	_until_recheck -= delta
	if _until_recheck <= 0.0:
		_recheck()


## Before the buttons get the key, so Enter can't also press one that kept the focus. A text
## box keeps its Enter.
func _input(event: InputEvent) -> void:
	if blocked.is_valid() and blocked.call():
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	if _button != null and _button.visible and event.is_action_pressed("accept_road_offer"):
		accept()
		get_viewport().set_input_as_handled()


## Looks for the path again and brings the tiles and the button up to date.
func _recheck() -> void:
	if _site == null:
		return
	if not _state.buildings.has(_site):
		_end_offer()
		return
	_until_recheck = RECHECK_SECONDS
	var rules := _state.rules
	var found := RoadOffer.path(_state, rules.offered_road, _site.entrance_cell(), rules.offered_road_max_tiles)
	if found != _cells:
		_cells = found
		_draw_tiles()
	_refresh_button()


func _end_offer() -> void:
	_site = null
	_cells = []
	_draw_tiles()
	_button.visible = false


func _refresh_button() -> void:
	_button.visible = not _cells.is_empty()
	if _cells.is_empty():
		return
	var cost := RoadLine.total_cost(_state.rules.offered_road, _cells.size())
	var price := "free" if cost.is_empty() else StockpileService.describe(cost)
	_button.disabled = not _state.stockpile.can_afford(cost)
	_button.text = "Lay road: %s (%s)" % [price, "not enough" if _button.disabled else KeyBindings.label(&"accept_road_offer")]


func _draw_tiles() -> void:
	for tile in _tiles:
		remove_child(tile)
		tile.queue_free()
	_tiles.clear()
	for cell in _cells:
		var tile := MeshInstance3D.new()
		tile.mesh = _tile_mesh()
		tile.transform = _map_view.ground_transform(cell).translated(Vector3(0, LIFT, 0))
		PhotoMode.mark_overlay(tile)
		add_child(tile)
		_tiles.append(tile)


func _tile_mesh() -> PlaneMesh:
	if _mesh == null:
		_mesh = PlaneMesh.new()
		_mesh.size = Vector2.ONE * _map_view.settings.tile_size * TILE_SHARE
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(_state.rules.offered_road.color, TILE_ALPHA)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		PreviewStyle.set_pattern(material, PreviewStyle.Pattern.DOTS)
		_mesh.material = material
	return _mesh
