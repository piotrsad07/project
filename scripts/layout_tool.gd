class_name LayoutTool
extends Node3D
## Saving and placing layouts. CAPTURE: drag a rectangle of tiles over buildings and roads.
## PLACE: a see-through copy follows the mouse (build_rotate turns it) and a click places it
## (PlaceLayoutCommand). Right-click or Escape leaves.

signal message(text: String)
## A rectangle was dragged over something worth saving.
signal captured(layout: Dictionary)

enum Mode { OFF, CAPTURE, PLACE }

const AREA_COLOR := Color(0.3, 0.6, 1.0, 0.3)
const FITS_COLOR := Color(0.2, 0.85, 0.3, 0.5)
const BLOCKED_COLOR := Color(1.0, 0.15, 0.15, 0.5)
const LOCKED_COLOR := Color(0.45, 0.45, 0.45, 0.5)
const FLAT_HEIGHT := 0.1

## Plan mode: set by MapTools when placing starts.
var planning := false

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _mode := Mode.OFF
var _layout: Dictionary = {}
var _from: Variant = null
var _origin := Vector2i.ZERO
var _area: MeshInstance3D
var _ghosts: Node3D


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_area = _flat_box(AREA_COLOR)
	_area.visible = false
	add_child(_area)
	_ghosts = Node3D.new()
	add_child(_ghosts)


func start_capture() -> void:
	cancel()
	_mode = Mode.CAPTURE


func start_placing(layout: Dictionary) -> void:
	cancel()
	_mode = Mode.PLACE
	_layout = layout
	_build_ghosts()
	var locked: PackedStringArray = []
	for spot in PlaceLayoutCommand.spots(_state, _layout, Vector2i.ZERO):
		var type: BuildingDef = spot["type"]
		if spot["locked"] and not locked.has(type.display_name):
			locked.append(type.display_name)
	if not locked.is_empty():
		message.emit("Locked here, will be left out: %s" % ", ".join(locked))


func cancel() -> void:
	_mode = Mode.OFF
	_from = null
	if _area != null:
		_area.visible = false
		_clear_ghosts()


func is_active() -> bool:
	return _mode != Mode.OFF


func _process(_delta: float) -> void:
	if _mode == Mode.OFF:
		return
	var cell: Variant = _mouse_cell()
	_ghosts.visible = cell != null
	if cell == null:
		return
	if _mode == Mode.PLACE:
		var size := Layout.size(_layout)
		preview_at((cell as Vector2i) - Vector2i(int(size.x / 2.0), int(size.y / 2.0)))
	elif _from != null:
		_show_area(_rect(_from, cell))


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event.is_action_pressed("build_cancel") or event.is_action_pressed("build_cancel_click"):
		cancel()
	elif event.is_action_pressed("build_place"):
		if _mode == Mode.PLACE:
			place_at(_origin)
		else:
			_from = _mouse_cell()
	elif event.is_action_released("build_place") and _mode == Mode.CAPTURE and _from != null:
		var cell: Variant = _mouse_cell()
		capture(_rect(_from, cell if cell != null else _from))
	elif _mode == Mode.PLACE and event.is_action_pressed("build_rotate_ccw", false, true):
		turn(-1)
	elif _mode == Mode.PLACE and event.is_action_pressed("build_rotate_cw", false, true):
		turn(1)
	else:
		return
	get_viewport().set_input_as_handled()


func capture(area: Rect2i) -> void:
	var layout := Layout.capture(_state, area)
	cancel()
	if layout.is_empty():
		message.emit("No buildings or roads there")
	else:
		captured.emit(layout)


func turn(steps: int) -> void:
	_layout = Layout.turned(_layout, steps)
	_build_ghosts()
	preview_at(_origin)


## Shows the copy with its top-left corner on this tile.
func preview_at(origin: Vector2i) -> void:
	_origin = origin
	var ghosts := _ghosts.get_children()
	var index := 0
	for spot in PlaceLayoutCommand.spots(_state, _layout, origin):
		var type: BuildingDef = spot["type"]
		var model := ghosts[index] as Node3D
		model.position = _map_view.footprint_center(spot["position"],
				Footprint.rotated_size(type.footprint, spot["rotation"]))
		var color := LOCKED_COLOR if spot["locked"] else (FITS_COLOR if spot["fits"] else BLOCKED_COLOR)
		(model.get_meta(&"material") as StandardMaterial3D).albedo_color = color
		index += 1
	for entry: Dictionary in _layout["roads"]:
		var road := Layout.road_of(entry)
		if road == null:
			continue
		var cell := origin + Vector2i(int(entry["x"]), int(entry["y"]))
		var tile := ghosts[index] as MeshInstance3D
		tile.transform = _map_view.ground_transform(cell).translated(Vector3(0, FLAT_HEIGHT / 2.0, 0))
		var ok := _state.road_at(cell) == road or _state.can_place_road(cell, road)
		(tile.get_meta(&"material") as StandardMaterial3D).albedo_color = FITS_COLOR if ok else BLOCKED_COLOR
		index += 1


func place_at(origin: Vector2i) -> void:
	var command := PlaceLayoutCommand.new(_layout, origin, planning)
	if _state.execute(command):
		message.emit(command.summary())
		cancel()
	else:
		message.emit("Something is in the way")


## Buildings first, then road tiles: the order preview_at walks them.
func _build_ghosts() -> void:
	_clear_ghosts()
	for spot in PlaceLayoutCommand.spots(_state, _layout, Vector2i.ZERO):
		var material := UpgradeTool._material(FITS_COLOR)
		var model := BuildingModel.create(spot["type"], _map_view.settings.tile_size, material)
		model.set_meta(&"material", material)
		_ghosts.add_child(model)
		model.set_rotation_degrees_cw(spot["rotation"])
	for entry: Dictionary in _layout["roads"]:
		if Layout.road_of(entry) != null:
			_ghosts.add_child(_flat_box(FITS_COLOR))


func _clear_ghosts() -> void:
	for ghost in _ghosts.get_children():
		_ghosts.remove_child(ghost)
		ghost.queue_free()


func _flat_box(color: Color) -> MeshInstance3D:
	var material := UpgradeTool._material(color)
	var mesh := BoxMesh.new()
	var tile := _map_view.settings.tile_size
	mesh.size = Vector3(tile, FLAT_HEIGHT, tile)
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.set_meta(&"material", material)
	return instance


func _show_area(area: Rect2i) -> void:
	var tile := _map_view.settings.tile_size
	(_area.mesh as BoxMesh).size = Vector3(area.size.x * tile, FLAT_HEIGHT, area.size.y * tile)
	_area.position = _map_view.footprint_center(area.position, area.size) + Vector3(0, FLAT_HEIGHT, 0)
	_area.visible = true


func _mouse_cell() -> Variant:
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		return null
	return _map_view.world_to_grid(hit as Vector3)


## The tiles from one corner to the other, both included.
static func _rect(a: Vector2i, b: Vector2i) -> Rect2i:
	return Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE)
