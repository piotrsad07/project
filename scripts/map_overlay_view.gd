class_name MapOverlayView
extends Node3D
## A colouring of the ground with a small colour key (walking time, tired soil). One view shows
## at a time: showing another replaces it. Esc closes it when no tool is using the key. View only:
## whoever shows a view works out the colours, and calls show_view again to refresh them.

## Sent when another view shows or the view closes (&"" then).
signal view_changed(id: StringName)

## Above road and work radius tints, so they don't flicker.
const LIFT := 0.07
const SWATCH_SIZE := 16.0
## Where the key sits, measured up from the bottom of the screen (above the Undo and road offer buttons).
const KEY_BOTTOM := -168.0
## ...and right of the middle, clear of the open build menu.
const KEY_SHIFT := 150.0

## Returns true while something else should get Esc first.
var busy: Callable

var _map_view: MapView
var _tiles: MultiMeshInstance3D
var _panel: PanelContainer
var _rows: HBoxContainer
var _view: StringName = &""
var _cells: Dictionary[Vector2i, Color] = {}


func setup(map_view: MapView) -> void:
	_map_view = map_view
	_make_tiles()
	_make_key_panel()
	hide_view()


## Shows these tiles in these colours (see-through colours look best). `key` lists what the
## colours mean: {"color": Color, "text": String} per entry.
func show_view(id: StringName, cells: Dictionary[Vector2i, Color], key: Array[Dictionary]) -> void:
	var changed := id != _view
	_view = id
	_cells = cells.duplicate()
	_draw_tiles()
	_fill_key(key)
	visible = true
	_panel.visible = true
	if changed:
		view_changed.emit(id)


func hide_view() -> void:
	var changed := _view != &""
	_view = &""
	_cells.clear()
	visible = false
	_panel.visible = false
	if changed:
		view_changed.emit(_view)


## The id of the view that is showing (&"" if none).
func current_view() -> StringName:
	return _view


## The coloured tiles. Used by tests.
func shown_cells() -> Dictionary[Vector2i, Color]:
	return _cells


## The words of the colour key, in order. Used by tests.
func key_texts() -> PackedStringArray:
	var result: PackedStringArray = []
	for row in _rows.get_children():
		result.append((row.get_child(1) as Label).text)
	return result


func _unhandled_input(event: InputEvent) -> void:
	if _view == &"" or not event.is_action_pressed("pause_menu"):
		return
	if busy.is_valid() and busy.call():
		return
	hide_view()
	get_viewport().set_input_as_handled()


func _make_tiles() -> void:
	var t := _map_view.settings.tile_size
	var plane := PlaneMesh.new()
	plane.size = Vector2(t * 0.96, t * 0.96)
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	plane.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = plane
	_tiles = MultiMeshInstance3D.new()
	_tiles.name = "OverlayTiles"
	_tiles.multimesh = multimesh
	_tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PhotoMode.mark_overlay(_tiles)
	add_child(_tiles)


## The key is on its own CanvasLayer, which photo mode hides.
func _make_key_panel() -> void:
	var layer := CanvasLayer.new()
	layer.name = "OverlayKeyLayer"
	layer.layer = 0   # under the panels, scrolls and Esc menu
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.name = "OverlayKey"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_bottom = KEY_BOTTOM
	_panel.offset_top = KEY_BOTTOM
	_panel.offset_left = KEY_SHIFT
	_panel.offset_right = KEY_SHIFT
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(_panel)
	_rows = HBoxContainer.new()
	_rows.add_theme_constant_override("separation", 16)
	_panel.add_child(_rows)


func _draw_tiles() -> void:
	var multimesh := _tiles.multimesh
	multimesh.instance_count = _cells.size()
	var i := 0
	for cell in _cells:
		multimesh.set_instance_transform(i, _map_view.ground_transform(cell).translated(Vector3(0, LIFT, 0)))
		multimesh.set_instance_color(i, _cells[cell])
		i += 1


func _fill_key(key: Array[Dictionary]) -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for entry in key:
		var row := HBoxContainer.new()
		var swatch := ColorRect.new()
		swatch.color = Color(entry["color"] as Color, 1.0)
		swatch.custom_minimum_size = Vector2(SWATCH_SIZE, SWATCH_SIZE)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := Label.new()
		label.text = entry["text"]
		row.add_child(swatch)
		row.add_child(label)
		_rows.add_child(row)
