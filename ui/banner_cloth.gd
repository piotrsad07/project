class_name BannerCloth
extends Control
## A hanging cloth with a V-cut tail, a horizontal shade and a dashed inner stitch. Only draws.
## Put it inside a BaseButton: it brightens while that button is hovered and darkens while it is disabled.

const TAIL_FRACTION: float = 0.85
const STITCH_INSET: float = 5.0
const HOVER_BRIGHTNESS: float = 1.15
const DISABLED_DARKEN: float = 0.6
## Shade stops across the width: fraction, colour (alpha = strength).
const SHADE_STOPS: Array[float] = [0.0, 0.3, 0.5, 0.62, 1.0]

var colour: Color = Color.WHITE:
	set(value):
		colour = value
		queue_redraw()
## Colour of the dashed stitch.
var stitch_colour: Color = UiPalette.BANNER_STITCH:
	set(value):
		stitch_colour = value
		queue_redraw()
## Distance from the bottom edge where the stitch stops (the tail is below it).
var stitch_bottom_gap: float = 26.0:
	set(value):
		stitch_bottom_gap = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	var button := get_parent() as BaseButton
	if button != null:
		button.mouse_entered.connect(queue_redraw)
		button.mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	for i in range(SHADE_STOPS.size() - 1):
		var x0 := w * SHADE_STOPS[i]
		var x1 := w * SHADE_STOPS[i + 1]
		var points := PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, _bottom_at(x1, w, h)), Vector2(x0, _bottom_at(x0, w, h))])
		var colours := PackedColorArray([_shaded(SHADE_STOPS[i]), _shaded(SHADE_STOPS[i + 1]), _shaded(SHADE_STOPS[i + 1]), _shaded(SHADE_STOPS[i])])
		draw_polygon(points, colours)
	_draw_stitch(w, h)


## Bottom edge height at x: full height at the sides, 85% in the middle.
func _bottom_at(x: float, w: float, h: float) -> float:
	var middle_pull := 1.0 - absf(x - w / 2.0) / (w / 2.0)
	return h - h * (1.0 - TAIL_FRACTION) * middle_pull


## The cloth colour at a fraction of the width, with shade, hover and disabled applied.
func _shaded(fraction: float) -> Color:
	var shade := _shade_at(fraction)
	var result := colour.lerp(Color(shade.r, shade.g, shade.b), shade.a)
	var button := get_parent() as BaseButton
	if button != null and button.disabled:
		return Color(result.r * DISABLED_DARKEN, result.g * DISABLED_DARKEN, result.b * DISABLED_DARKEN, 1.0)
	if button != null and button.is_hovered():
		return Color(minf(result.r * HOVER_BRIGHTNESS, 1.0), minf(result.g * HOVER_BRIGHTNESS, 1.0), minf(result.b * HOVER_BRIGHTNESS, 1.0), 1.0)
	return result


func _shade_at(fraction: float) -> Color:
	var stops: Array[Color] = [Color(0, 0, 0, 0.28), Color(1, 1, 1, 0.1), Color(0, 0, 0, 0.04), Color(0, 0, 0, 0.04), Color(0, 0, 0, 0.32)]
	for i in range(SHADE_STOPS.size() - 1):
		if fraction <= SHADE_STOPS[i + 1]:
			var span := SHADE_STOPS[i + 1] - SHADE_STOPS[i]
			return stops[i].lerp(stops[i + 1], (fraction - SHADE_STOPS[i]) / span)
	return stops[stops.size() - 1]


func _draw_stitch(w: float, h: float) -> void:
	var bottom := h - stitch_bottom_gap
	if bottom <= 0.0:
		return
	var left := STITCH_INSET
	var right := w - STITCH_INSET
	draw_dashed_line(Vector2(left, 0), Vector2(left, bottom), stitch_colour, 1.0, 3.0)
	draw_dashed_line(Vector2(right, 0), Vector2(right, bottom), stitch_colour, 1.0, 3.0)
	draw_dashed_line(Vector2(left, bottom), Vector2(right, bottom), stitch_colour, 1.0, 3.0)
