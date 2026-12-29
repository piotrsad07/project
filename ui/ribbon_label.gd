class_name RibbonLabel
extends MarginContainer
## A ribbon with swallow-tail ends behind a label. Green normally, red while `paused`.
## The label inside uses the RibbonLabel theme variation.

var _label: Label


func _init() -> void:
	add_theme_constant_override("margin_top", 5)
	add_theme_constant_override("margin_bottom", 5)
	add_theme_constant_override("margin_left", 18)
	add_theme_constant_override("margin_right", 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudArt.prepare(self)
	_label = Label.new()
	_label.theme_type_variation = &"RibbonLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


var paused: bool = false:
	set(value):
		paused = value
		queue_redraw()


var text: String:
	get:
		return _label.text
	set(value):
		if _label.text != value:
			_label.text = value
			update_minimum_size()
			queue_redraw()


## The ribbon outline for a rectangle of this size.
static func shape(width: float, height: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(width, 0.0), Vector2(0.94 * width, height / 2.0),
		Vector2(width, height), Vector2(0.0, height), Vector2(0.06 * width, height / 2.0),
	])


func _draw() -> void:
	var colour := UiPalette.RIBBON_PAUSED if paused else UiPalette.RIBBON
	var points := shape(size.x, size.y)
	draw_colored_polygon(points, colour, HudArt.cloth_uvs(points), HudArt.CLOTH)
	points.append(points[0])
	draw_polyline(points, UiPalette.TRIM_INK, 3.0, true)
	draw_polyline(points, UiPalette.TRIM_GOLD, 1.0, true)
