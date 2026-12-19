class_name HudPole
extends Control
## The wooden pole across the top of the screen that the banners and rope tags hang from.
## Only draws; it never takes the mouse. It stretches from the left edge to just before
## the sundial (`right_gap` pixels from the right edge).

## Distance from the top of the screen to the top of the pole.
@export var pole_top := 8.0
## Thickness of the pole.
@export var pole_height := 10.0
## Left end of the pole.
@export var left := 8.0
## Room left free on the right for the sundial.
@export var right_gap := 248.0
## Radius of the gold knob on each end.
@export var knob_radius := 9.0

const _BANDS := 5


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = pole_top + pole_height + knob_radius
	resized.connect(queue_redraw)


## Left and right x of the pole for the current width.
func pole_span() -> Vector2:
	return Vector2(left, maxf(left + 2.0 * knob_radius, size.x - right_gap))


func _draw() -> void:
	var span := pole_span()
	_draw_shadow(span)
	_draw_wood(span)
	_draw_knob(Vector2(span.x, pole_top + pole_height * 0.5))
	_draw_knob(Vector2(span.y, pole_top + pole_height * 0.5))


func _draw_shadow(span: Vector2) -> void:
	var shadow := Rect2(span.x, pole_top + 3.0, span.y - span.x, pole_height)
	draw_rect(shadow, Color(0.0, 0.0, 0.0, 0.35))


## The pole as a few horizontal bands from the light top colour to the dark bottom one.
func _draw_wood(span: Vector2) -> void:
	var band_height := pole_height / _BANDS
	for band in _BANDS:
		var weight := float(band) / float(_BANDS - 1)
		var colour := UiPalette.POLE_TOP.lerp(UiPalette.POLE_BOTTOM, weight)
		var rect := Rect2(span.x, pole_top + band * band_height, span.y - span.x, band_height + 0.5)
		draw_rect(rect, colour)


func _draw_knob(centre: Vector2) -> void:
	draw_circle(centre, knob_radius, UiPalette.KNOB_DARK)
	draw_circle(centre - Vector2(1.0, 1.0), knob_radius * 0.8, UiPalette.KNOB_MID)
	draw_circle(centre - Vector2(2.5, 2.5), knob_radius * 0.35, UiPalette.KNOB_LIGHT)
