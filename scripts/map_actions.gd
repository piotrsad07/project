class_name MapActions
extends Node
## Things done to the world itself: searching a ruin (click) and naming a place (L).

## Sent with a line for the message label.
@warning_ignore("unused_signal")
signal message(text: String)
signal ruin_clicked(cell: Vector2i)

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _name_box := LineEdit.new()
var _named_cell: Vector2i


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_name_box.placeholder_text = "Name this place, then press Enter"
	_name_box.max_length = NamePlaceCommand.MAX_LENGTH
	_name_box.custom_minimum_size.x = 320.0
	_name_box.visible = false
	_name_box.text_submitted.connect(_on_name_submitted)
	_name_box.focus_exited.connect(_name_box.hide)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(_name_box)


## Esc, or a click anywhere else, closes the name box without naming anything.
func _input(event: InputEvent) -> void:
	if not _name_box.visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		_name_box.hide()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.is_pressed() \
			and not _name_box.get_global_rect().has_point((event as InputEventMouseButton).position):
		_name_box.hide()


func _unhandled_input(event: InputEvent) -> void:
	if _state == null:
		return
	var naming := event.is_action_pressed(&"name_place")
	if not naming and not event.is_action_pressed(&"search_ruin"):
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		return
	if naming:
		_open_name_box(_map_view.world_to_grid(hit as Vector3))
		get_viewport().set_input_as_handled()
		return
	var cell := _map_view.world_to_grid(hit as Vector3)
	if _state.is_on_map(cell) and _state.map.get_tile(cell.x, cell.y) == MapData.Tile.RUIN:
		ruin_clicked.emit(cell)
		get_viewport().set_input_as_handled()


func _open_name_box(cell: Vector2i) -> void:
	_named_cell = cell
	_name_box.text = _state.life.places.get(cell, "")
	_name_box.position = get_viewport().get_mouse_position()
	_name_box.show()
	_name_box.grab_focus()


func _on_name_submitted(text: String) -> void:
	_state.execute(NamePlaceCommand.new(_named_cell, text))
	_name_box.hide()
