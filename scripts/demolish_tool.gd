class_name DemolishTool
extends Node3D
## Demolish mode. Pick Demolish in the build panel, then click a building to demolish it.
## The building under the mouse gets a red highlight. Right-click or Escape
## (demolish_cancel) leaves the mode. Each click is a DemolishBuildingCommand.
## Roads and empty tiles are not affected.

## Sent with a short sentence about what was demolished (shown as a message).
signal demolished(message: String)

const HIGHLIGHT_COLOR := Color(1.0, 0.15, 0.15, 0.45)
## The highlight is a little bigger than the building so the two don't flicker against each other.
const HIGHLIGHT_MARGIN := 1.04

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _active: bool = false
var _hovered: PlacedBuilding
var _highlight: MeshInstance3D
var _highlight_material: StandardMaterial3D


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_highlight_material = StandardMaterial3D.new()
	_highlight_material.albedo_color = HIGHLIGHT_COLOR
	_highlight_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight = MeshInstance3D.new()
	_highlight.name = "DemolishHighlight"
	_highlight.visible = false
	add_child(_highlight)


## Starts demolish mode (called by the build panel).
func start() -> void:
	_active = true


## Leaves demolish mode and hides the highlight.
func cancel() -> void:
	_active = false
	_set_hovered(null)


func is_active() -> bool:
	return _active


## The building the mouse is over right now (null if none, or not in demolish mode).
func hovered_building() -> PlacedBuilding:
	return _hovered


func _process(_delta: float) -> void:
	if not _active:
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		_set_hovered(null)
		return
	hover_cell(_map_view.world_to_grid(hit as Vector3))


## Highlights the building on this tile, if any. (The mouse does this every frame.)
func hover_cell(cell: Vector2i) -> void:
	var under_mouse := _state.building_at(cell)
	_set_hovered(null if under_mouse != null and under_mouse.type.is_pile else under_mouse)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("demolish_cancel"):
		cancel()
	elif event.is_action_pressed("demolish_confirm"):
		demolish_hovered()
	else:
		return
	get_viewport().set_input_as_handled()


## Demolishes the highlighted building, if there is one. Stays in demolish mode.
func demolish_hovered() -> void:
	if _hovered == null:
		return
	var building := _hovered
	var was_site := building.is_under_construction()
	var command := DemolishBuildingCommand.new(building.grid_position)
	if _state.execute(command):
		_set_hovered(null)
		demolished.emit(demolish_message(building, was_site, command))


## The sentence shown after a demolish: "Demolished Woodcutter, refunded 5 Wood". Call it after
## the command ran (it reads the refund and the pile from it). Also used by the building panel.
static func demolish_message(building: PlacedBuilding, was_site: bool, command: DemolishBuildingCommand) -> String:
	var refund := command.refund
	var refund_text := "refunded %s" % StockpileService.describe(refund) if not refund.is_empty() else "no refund"
	var pile_text := ", goods fell on the ground" if command.pile != null else ""
	var what := "%s site" % building.type.display_name if was_site else building.type.display_name
	return "Demolished %s, %s%s" % [what, refund_text, pile_text]


func _set_hovered(building: PlacedBuilding) -> void:
	_hovered = building
	if building == null:
		_highlight.visible = false
		return
	var t := _map_view.settings.tile_size
	var size := building.size()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x * t, building.type.height, size.y * t) * HIGHLIGHT_MARGIN
	mesh.material = _highlight_material
	_highlight.mesh = mesh
	_highlight.position = _map_view.footprint_center(building.grid_position, size) \
		+ Vector3(0, building.type.height / 2.0, 0)
	_highlight.visible = true
