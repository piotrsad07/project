class_name SoilView
extends Node
## The tired soil view: colours every farm tile by how tired it is (MapOverlayView), with the
## toggle_soil_view action or the build menu's button. View only; the rules live in FieldService.

const VIEW_ID := &"tired_soil"
const FRESH_COLOR := Color(0.2, 0.55, 0.85, 0.55)
const LITTLE_COLOR := Color(0.93, 0.85, 0.2, 0.6)
const TIRED_COLOR := Color(0.95, 0.55, 0.1, 0.65)
const WORST_COLOR := Color(0.7, 0.05, 0.2, 0.75)
## How often (real seconds) the colours are worked out again while showing.
const REFRESH_SECONDS := 0.5

## Returns true while a menu or scroll is up, when the key does nothing.
var busy: Callable

var _state: GameState
var _overlay: MapOverlayView
var _since_refresh := 0.0


func setup(state: GameState, overlay: MapOverlayView) -> void:
	_state = state
	_overlay = overlay


func is_showing() -> bool:
	return _overlay.current_view() == VIEW_ID


func toggle() -> void:
	if is_showing():
		_overlay.hide_view()
	else:
		_show()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_soil_view", false, true):
		if busy.is_valid() and busy.call():
			return
		toggle()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_showing():
		return
	_since_refresh += delta
	if _since_refresh >= REFRESH_SECONDS:
		_show()


func _show() -> void:
	_since_refresh = 0.0
	var cells: Dictionary[Vector2i, Color] = {}
	for building in _state.buildings:
		var work := building.type.work as FarmWork
		if work == null or not work.tires_soil():
			continue
		for cell in _state.fields.cells_of(building):
			cells[cell] = _color_for(cell)
	# Ground that is still tired after its field was removed.
	for entry in _state.fields.export_soil():
		var cell := Vector2i(entry[0], entry[1])
		if not _state.fields.is_field(cell):
			cells[cell] = _color_for(cell)
	_overlay.show_view(VIEW_ID, cells, _key())


func _color_for(cell: Vector2i) -> Color:
	var steps := _state.fields.tiredness(cell)
	if steps == 0:
		return FRESH_COLOR
	if not _state.fields.is_tired(cell):
		return LITTLE_COLOR
	return WORST_COLOR if steps >= _state.fields.soil.max_tiredness else TIRED_COLOR


func _key() -> Array[Dictionary]:
	return [
		{"color": FRESH_COLOR, "text": "Fresh soil"},
		{"color": LITTLE_COLOR, "text": "A little tired"},
		{"color": TIRED_COLOR, "text": "Tired: less of the same crop"},
		{"color": WORST_COLOR, "text": "Very tired"},
	]
