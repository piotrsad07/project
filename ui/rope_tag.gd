class_name RopeTag
extends Control
## One wooden plank hanging on two strings (drawn, not a texture). The plank holds a number
## and a small caption. Hovering it shows `tooltip_text`.

## The plank was clicked.
signal pressed

const TAG_WIDTH := 76.0
const STRING_HEIGHT := 12.0
const STRING_WIDTH := 2.0
const STRING_SPAN := 56.0
const PLANK_HEIGHT := 50.0
const PLANK_RADIUS := 4.0
const SHADOW_OFFSET := 4.0

var _number: Label
var _caption: Label


func _init() -> void:
	custom_minimum_size = Vector2(TAG_WIDTH, STRING_HEIGHT + PLANK_HEIGHT)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_number = _make_label(&"TagNumberLabel", UiPalette.PLANK_TEXT)
	_caption = _make_label(&"TagCaptionLabel", UiPalette.PLANK_CAPTION)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	column.position = Vector2(0, STRING_HEIGHT)
	column.size = Vector2(TAG_WIDTH, PLANK_HEIGHT)
	column.add_child(_number)
	column.add_child(_caption)
	add_child(column)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"select_building"):
		pressed.emit()
		accept_event()


func set_texts(number: String, caption: String, caption_colour: Color = UiPalette.PLANK_CAPTION) -> void:
	_number.text = number
	_caption.text = caption
	_caption.add_theme_color_override("font_color", caption_colour)


func number_text() -> String:
	return _number.text


func caption_text() -> String:
	return _caption.text


func _make_label(variation: StringName, colour: Color) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.add_theme_color_override("font_color", colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _draw() -> void:
	var left := (TAG_WIDTH - STRING_SPAN) / 2.0
	for x in [left, left + STRING_SPAN - STRING_WIDTH]:
		draw_rect(Rect2(x, 0.0, STRING_WIDTH, STRING_HEIGHT + 1.0), UiPalette.PLANK_EDGE)
	var plank := Rect2(0.0, STRING_HEIGHT, TAG_WIDTH, PLANK_HEIGHT)
	_draw_shadow(plank)
	_draw_plank(plank)
	draw_line(plank.position + Vector2(PLANK_RADIUS, 1.5), plank.position + Vector2(TAG_WIDTH - PLANK_RADIUS, 1.5), Color(1.0, 0.86, 0.63, 0.35), 1.0)


func _draw_shadow(plank: Rect2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, 0.3)
	box.set_corner_radius_all(int(PLANK_RADIUS))
	box.shadow_size = 4
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	draw_style_box(box, Rect2(plank.position + Vector2(0.0, SHADOW_OFFSET * 0.5), plank.size))


## The plank fill: an eight-point shape with small cut corners whose vertex colours run from
## PLANK_TOP to PLANK_BOTTOM (drawn at once; a GradientTexture2D is built later and would
## show white on the first draw).
func _draw_plank(plank: Rect2) -> void:
	var cut := PLANK_RADIUS * 0.6
	var top := plank.position.y
	var bottom := plank.end.y
	var points := PackedVector2Array([
		Vector2(plank.position.x + cut, top), Vector2(plank.end.x - cut, top),
		Vector2(plank.end.x, top + cut), Vector2(plank.end.x, bottom - cut),
		Vector2(plank.end.x - cut, bottom), Vector2(plank.position.x + cut, bottom),
		Vector2(plank.position.x, bottom - cut), Vector2(plank.position.x, top + cut),
	])
	var colours := PackedColorArray()
	for point in points:
		colours.append(UiPalette.PLANK_TOP.lerp(UiPalette.PLANK_BOTTOM, (point.y - top) / plank.size.y))
	draw_polygon(points, colours)
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.set_border_width_all(1)
	edge.border_color = UiPalette.PLANK_EDGE
	edge.set_corner_radius_all(int(PLANK_RADIUS))
	draw_style_box(edge, plank)
