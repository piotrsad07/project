class_name RoadPlacer
extends Node3D
## Lets the player lay roads. Pick a road in the build panel, then click a tile,
## or hold the left mouse button and drag to lay a line of road.
## Right-click or Escape (build_cancel) stops. Each tile is a PlaceRoadCommand.

## Sent with a short explanation when a road can't be afforded.
signal placement_problem(message: String)

const VALID_COLOR := Color(0.2, 1.0, 0.3, 0.45)
const BLOCKED_COLOR := Color(1.0, 0.2, 0.2, 0.45)
const PREVIEW_HEIGHT := 0.12

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _road: RoadDef
var _cell: Vector2i
var _is_dragging: bool = false
var _preview: MeshInstance3D
var _preview_material: StandardMaterial3D
var _warned_cost: bool = false


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_preview_material = StandardMaterial3D.new()
	_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## Starts road mode for a road type (called by the build panel).
func start_placing(road: RoadDef) -> void:
	_remove_preview()
	_road = road
	_warned_cost = false
	_preview = MeshInstance3D.new()
	_preview.name = "RoadPreview"
	var mesh := BoxMesh.new()
	var t := _map_view.settings.tile_size
	mesh.size = Vector3(t, PREVIEW_HEIGHT, t)
	mesh.material = _preview_material
	_preview.mesh = mesh
	add_child(_preview)
	_update_preview()


func cancel() -> void:
	_road = null
	_is_dragging = false
	_remove_preview()


func is_placing() -> bool:
	return _road != null


func _process(_delta: float) -> void:
	if not is_placing():
		return
	_update_preview()
	if _is_dragging:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_try_place()
		else:
			_is_dragging = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_placing():
		return
	if event.is_action_pressed("build_cancel"):
		cancel()
	elif event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_LEFT:
			_is_dragging = true
			_try_place()
		elif button == MOUSE_BUTTON_RIGHT:
			cancel()
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


## Sends a PlaceRoadCommand for the tile under the mouse. Stays in road mode.
func _try_place() -> void:
	if _state.execute(PlaceRoadCommand.new(_road, _cell)):
		return
	if not _state.stockpile.can_afford(_road.cost) and _state.can_place_road(_cell, _road):
		placement_problem.emit(_missing_text())


## Moves the preview to the tile under the mouse and colours it green or red.
func _update_preview() -> void:
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		_preview.visible = false
		return
	_cell = _map_view.world_to_grid(hit as Vector3)
	_preview.position = _map_view.footprint_center(_cell, Vector2i.ONE) + Vector3(0, PREVIEW_HEIGHT / 2.0, 0)
	var affordable := _state.stockpile.can_afford(_road.cost)
	if not affordable and not _warned_cost:
		placement_problem.emit(_missing_text())
	_warned_cost = not affordable
	var valid := affordable and _state.can_place_road(_cell, _road)
	_preview_material.albedo_color = VALID_COLOR if valid else BLOCKED_COLOR
	_preview.visible = true


func _missing_text() -> String:
	var missing := _state.stockpile.missing(_road.cost)
	var parts: PackedStringArray = []
	for resource in missing:
		parts.append("%d more %s" % [missing[resource], resource.display_name.to_lower()])
	return "Not enough resources for %s: need %s" % [_road.display_name.to_lower(), ", ".join(parts)]


func _remove_preview() -> void:
	if _preview != null:
		_preview.queue_free()
		_preview = null
