class_name BuildingPlacer
extends Node3D
## Shows a see-through preview of the chosen building under the mouse.
## Left-click asks the game state to place it; right-click or Escape cancels;
## holding Shift (build_repeat) while clicking keeps the building chosen, to place another;
## R / Shift+R rotate it (Input Map actions build_rotate_cw / build_rotate_ccw).

## Sent with a short explanation when the building can't be afforded.
signal placement_problem(message: String)

const VALID_COLOR := Color(0.2, 1.0, 0.3, 0.45)
const BLOCKED_COLOR := Color(1.0, 0.2, 0.2, 0.45)

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _type: BuildingDef
var _grid_position: Vector2i
var _rotation: int = 0
## Last rotation used for each building type id, so the next one starts the same way.
var _last_rotation: Dictionary[StringName, int] = {}
var _preview: BuildingModel
var _preview_material: StandardMaterial3D
## Remembers if we already told the player they can't afford it, to avoid repeating.
var _warned_cost: bool = false
var _warned_deposit: bool = false
var _warned_door := false
## Tints the work radius while placing a building that has one (woodcutter).
var _radius: WorkRadiusView


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_preview_material = StandardMaterial3D.new()
	_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_radius = WorkRadiusView.new()
	_radius.name = "PreviewWorkRadius"
	add_child(_radius)
	_radius.setup(map_view)


## Starts placement mode for a building type (called by the build panel).
func start_placing(type: BuildingDef) -> void:
	_remove_preview()
	_type = type
	_rotation = _last_rotation.get(type.id, 0)
	_warned_cost = false
	_preview = BuildingModel.create(type, _map_view.settings.tile_size, _preview_material)
	_preview.name = "Preview"
	add_child(_preview)
	_update_preview()


func cancel() -> void:
	_type = null
	_remove_preview()


func is_placing() -> bool:
	return _type != null


## Turns the preview a quarter turn: steps = 1 clockwise, -1 counter-clockwise.
func rotate_preview(steps: int) -> void:
	_rotation = Footprint.turn(_rotation, steps)
	_last_rotation[_type.id] = _rotation
	_update_preview()


func _process(_delta: float) -> void:
	if is_placing():
		_update_preview()


func _unhandled_input(event: InputEvent) -> void:
	if not is_placing():
		return
	# exact_match = true so Shift+R doesn't also count as plain R.
	if event.is_action_pressed("build_rotate_ccw", false, true):
		rotate_preview(-1)
	elif event.is_action_pressed("build_rotate_cw", false, true):
		rotate_preview(1)
	elif event.is_action_pressed("build_cancel"):
		cancel()
	elif event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_LEFT:
			_try_place()
		elif button == MOUSE_BUTTON_RIGHT:
			cancel()
		else:
			return
	else:
		return
	get_viewport().set_input_as_handled()


## Sends a PlaceBuildingCommand to the game state. Stays in placement mode if blocked.
func _try_place() -> void:
	_update_preview()
	place_at(_grid_position)


## Places the chosen building with its corner on this tile (a click does this for the tile
## under the mouse).
func place_at(grid_position: Vector2i) -> void:
	var command := PlaceBuildingCommand.new(_type, grid_position, _rotation)
	if _state.execute(command):
		_last_rotation[_type.id] = _rotation
		if Input.is_action_pressed("build_repeat"):
			_update_preview()
		else:
			cancel()
	elif not _state.can_afford(_type):
		placement_problem.emit(_missing_text())


## Moves the preview to the tile under the mouse, turns it, and colours it green or red.
func _update_preview() -> void:
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		_preview.visible = false
		_radius.hide_area()
		return
	var size := Footprint.rotated_size(_type.footprint, _rotation)
	var mouse_cell := _map_view.world_to_grid(hit as Vector3)
	# Centre bigger buildings on the mouse instead of hanging off one corner.
	# Whole tiles on purpose: a 3-wide building shifts 1 tile, a 2-wide one shifts 0.
	var centre_offset := Vector2i(int((size.x - 1) / 2.0), int((size.y - 1) / 2.0))
	_grid_position = mouse_cell - centre_offset
	_preview.position = _map_view.footprint_center(_grid_position, size)
	_preview.set_rotation_degrees_cw(_rotation)
	var affordable := _state.can_afford(_type)
	if not affordable and not _warned_cost:
		placement_problem.emit(_missing_text())
	_warned_cost = not affordable
	var valid := affordable and _state.can_place(_type, _grid_position, _rotation)
	var lacks := _type.requires_deposit != null and _state.lacks_deposit(_type, _grid_position, _rotation)
	if lacks and not _warned_deposit:
		placement_problem.emit(GameState.deposit_message(_type))
	_warned_deposit = lacks
	var cut_off := _state.lacks_door_route(_type, _grid_position, _rotation)
	if cut_off and not _warned_door:
		placement_problem.emit("Nobody can reach the door")
	_warned_door = cut_off
	_preview_material.albedo_color = VALID_COLOR if valid else BLOCKED_COLOR
	_preview.visible = true
	_radius.show_area(_type, _grid_position, _rotation)


## E.g. "Not enough resources: need 30 more wood, 10 more stone".
func _missing_text() -> String:
	var missing := _state.stockpile.missing(_type.cost)
	var parts: PackedStringArray = []
	for resource in missing:
		parts.append("%d more %s" % [missing[resource], resource.display_name.to_lower()])
	return "Not enough resources for %s: need %s" % [_type.display_name, ", ".join(parts)]


func _remove_preview() -> void:
	if _radius != null:
		_radius.hide_area()
	if _preview != null:
		_preview.queue_free()
		_preview = null
