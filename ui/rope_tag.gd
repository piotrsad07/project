class_name RopeTag
extends Control
## One wooden plank hanging on two strings (painted art). The plank holds a number
## and a small caption. Hovering it shows `tooltip_text`.

## The plank was clicked.
signal pressed

const TAG_WIDTH := 70.0
const STRING_HEIGHT := 12.0
const STRING_WIDTH := 2.0
const STRING_SPAN := 52.0
const PLANK_HEIGHT := 50.0
const SHADOW_OFFSET := 4.0

var _number: Label
var _caption: Label


func _init() -> void:
	custom_minimum_size = Vector2(TAG_WIDTH, STRING_HEIGHT + PLANK_HEIGHT)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudArt.prepare(self)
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
	draw_rect(Rect2(plank.position + Vector2(2.0, SHADOW_OFFSET), plank.size - Vector2(4.0, 0.0)), Color(0.0, 0.0, 0.0, 0.3))
	HudArt.slice(self, HudArt.PLANK, plank, HudArt.PLANK_MARGIN)
