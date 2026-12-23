class_name DemolishTool
extends Node3D
## Demolish mode. Pick Demolish in the build panel, then click a building to demolish it, or
## click a road or bridge tile to remove it (hold the button and drag to remove a line).
## What is under the mouse gets a red highlight. Right-click or Escape (demolish_cancel)
## leaves the mode. Each click is a DemolishBuildingCommand or a RemoveRoadCommand.
## Dragging never demolishes buildings. Empty tiles are not affected.
## A building with people, goods or animals is asked about first (see DemolishWarning).

## Sent with a short sentence about what was demolished, or why not (shown as a message).
signal demolished(message: String)

const HIGHLIGHT_COLOR := Color(1.0, 0.15, 0.15, 0.45)
## The highlight is a little bigger than the building so the two don't flicker against each other.
const HIGHLIGHT_MARGIN := 1.04
const ROAD_HIGHLIGHT_HEIGHT := 0.12

## Both set by Main. Without them nothing is asked.
var confirm_dialog: ConfirmDialog
var worker_system: WorkerSystem

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _active: bool = false
var _hovered: PlacedBuilding
## The hovered road tile (only when _road_hovered; a building wins over a road).
var _road_cell: Vector2i
var _road_hovered: bool = false
## True while the button is held to remove a line of road.
var _is_dragging: bool = false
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
	_is_dragging = false
	_set_hovered(null)


func is_active() -> bool:
	return _active


## The building the mouse is over right now (null if none, or not in demolish mode).
func hovered_building() -> PlacedBuilding:
	return _hovered


func _process(_delta: float) -> void:
	# The highlight stays on the building in question while the player answers.
	if not _active or (confirm_dialog != null and confirm_dialog.visible):
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		_set_hovered(null)
		return
	hover_cell(_map_view.world_to_grid(hit as Vector3))
	if _is_dragging:
		if Input.is_action_pressed("demolish_confirm"):
			drag_over_hovered()
		else:
			_is_dragging = false


## Highlights the building or road on this tile, if any. (The mouse does this every frame.)
func hover_cell(cell: Vector2i) -> void:
	var under_mouse := _state.building_at(cell)
	_set_hovered(null if under_mouse != null and under_mouse.type.is_pile else under_mouse)
	if under_mouse == null and _state.road_at(cell) != null:
		_set_hovered_road(cell)


## True if the mouse is over a road that a click would try to remove.
func is_road_hovered() -> bool:
	return _road_hovered


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("demolish_cancel"):
		cancel()
	elif event.is_action_pressed("demolish_confirm"):
		_is_dragging = _hovered == null
		demolish_hovered()
	else:
		return
	get_viewport().set_input_as_handled()


## Removes the road under the mouse, if there is one and it may go (used while dragging,
## so it stays quiet about a bridge that can't be removed).
func drag_over_hovered() -> void:
	if _road_hovered and _state.can_remove_road(_road_cell):
		demolish_hovered()


## Demolishes the highlighted building or road, if there is one. Stays in demolish mode.
func demolish_hovered() -> void:
	if _road_hovered:
		_remove_hovered_road()
		return
	if _hovered == null:
		return
	var building := _hovered
	var question := ""
	if confirm_dialog != null and worker_system != null:
		question = DemolishWarning.question(_state, building, worker_system.workers_of(building))
	if question.is_empty():
		_demolish(building)
	else:
		confirm_dialog.ask(question, _demolish.bind(building))


## The building may have burned down while the question was open.
func _demolish(building: PlacedBuilding) -> void:
	if not _state.buildings.has(building):
		return
	var was_site := building.is_under_construction()
	var command := DemolishBuildingCommand.new(building.grid_position)
	if _state.execute(command):
		_set_hovered(null)
		demolished.emit(demolish_message(building, was_site, command))


func _remove_hovered_road() -> void:
	var road := _state.road_at(_road_cell)
	var command := RemoveRoadCommand.new(_road_cell)
	if _state.execute(command):
		_set_hovered(null)
		demolished.emit(remove_road_message(road, command))
	elif road != null:
		demolished.emit("Can't remove the %s while someone is on it" % road.display_name.to_lower())


## "Removed Bridge, refunded 2 Wood". Call it after the command ran.
static func remove_road_message(road: RoadDef, command: RemoveRoadCommand) -> String:
	var refund_text := "refunded %s" % StockpileService.describe(command.refund) if not command.refund.is_empty() else "no refund"
	return "Removed %s, %s" % [road.display_name, refund_text]


## The sentence shown after a demolish: "Demolished Woodcutter, refunded 5 Wood". Call it after
## the command ran (it reads the refund and the pile from it). Also used by the building panel.
static func demolish_message(building: PlacedBuilding, was_site: bool, command: DemolishBuildingCommand) -> String:
	var refund := command.refund
	var refund_text := "refunded %s" % StockpileService.describe(refund) if not refund.is_empty() else "no refund"
	if was_site and building.move_of != null:
		return "Cancelled the move of %s, %s" % [building.move_of.display_name, refund_text]
	var pile_text := ", goods fell on the ground" if command.pile != null else ""
	var what := "%s site" % building.type.display_name if was_site else building.type.display_name
	return "Demolished %s, %s%s" % [what, refund_text, pile_text]


func _set_hovered(building: PlacedBuilding) -> void:
	_hovered = building
	_road_hovered = false
	if building == null:
		_highlight.visible = false
		return
	var t := _map_view.settings.tile_size
	var size := building.size()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x * t, building.type.height, size.y * t) * HIGHLIGHT_MARGIN
	mesh.material = _highlight_material
	_highlight.mesh = mesh
	_highlight.basis = Basis.IDENTITY
	_highlight.position = _map_view.footprint_center(building.grid_position, size) \
		+ Vector3(0, building.type.height / 2.0, 0)
	_highlight.visible = true


func _set_hovered_road(cell: Vector2i) -> void:
	_road_cell = cell
	_road_hovered = true
	var t := _map_view.settings.tile_size
	var mesh := BoxMesh.new()
	mesh.size = Vector3(t, ROAD_HIGHLIGHT_HEIGHT, t)
	mesh.material = _highlight_material
	_highlight.mesh = mesh
	_highlight.transform = _map_view.ground_transform(cell).translated(Vector3(0, ROAD_HIGHLIGHT_HEIGHT / 2.0, 0))
	_highlight.visible = true
