class_name BuildingPlacer
extends Node3D
## Shows a see-through preview of the chosen building under the mouse.
## Left-click asks the game state to place it; right-click or Escape cancels.

const VALID_COLOR := Color(0.2, 1.0, 0.3, 0.45)
const BLOCKED_COLOR := Color(1.0, 0.2, 0.2, 0.45)

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _type: BuildingType
var _grid_position: Vector2i
var _preview: MeshInstance3D
var _preview_material: StandardMaterial3D


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_create_preview()


## Starts placement mode for a building type (called by the build panel).
func start_placing(type: BuildingType) -> void:
	_type = type
	var mesh := _preview.mesh as BoxMesh
	mesh.size = BuildingsView.box_size(type, _map_view.settings.tile_size)
	_update_preview()


func cancel() -> void:
	_type = null
	_preview.visible = false


func is_placing() -> bool:
	return _type != null


func _process(_delta: float) -> void:
	if is_placing():
		_update_preview()


func _unhandled_input(event: InputEvent) -> void:
	if not is_placing():
		return
	if event.is_action_pressed("build_cancel"):
		cancel()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_LEFT:
			_try_place()
			get_viewport().set_input_as_handled()
		elif button == MOUSE_BUTTON_RIGHT:
			cancel()
			get_viewport().set_input_as_handled()


## Sends a PlaceBuildingCommand to the game state. Stays in placement mode if blocked.
func _try_place() -> void:
	_update_preview()
	var command := PlaceBuildingCommand.new(_type, _grid_position)
	if _state.execute(command):
		cancel()


## Moves the preview to the tile under the mouse and colours it green or red.
func _update_preview() -> void:
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		_preview.visible = false
		return
	var mouse_cell := _map_view.world_to_grid(hit as Vector3)
	# Centre bigger buildings on the mouse instead of hanging off one corner.
	_grid_position = mouse_cell - (_type.footprint - Vector2i.ONE) / 2
	_preview.position = _map_view.footprint_center(_grid_position, _type.footprint)
	_preview.position.y = (_preview.mesh as BoxMesh).size.y / 2.0
	var valid := _state.can_place(_type, _grid_position)
	_preview_material.albedo_color = VALID_COLOR if valid else BLOCKED_COLOR
	_preview.visible = true


func _create_preview() -> void:
	_preview_material = StandardMaterial3D.new()
	_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := BoxMesh.new()
	mesh.material = _preview_material
	_preview = MeshInstance3D.new()
	_preview.name = "Preview"
	_preview.mesh = mesh
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_preview.visible = false
	add_child(_preview)
