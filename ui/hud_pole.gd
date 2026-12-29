class_name HudPole
extends Control
## The carved oak beam across the top of the screen that the banners and rope tags hang from.
## Only draws; it never takes the mouse. It stretches from the left edge to just before
## the sundial (`right_gap` pixels from the right edge).

## Distance from the top of the screen to the top of the beam.
@export var pole_top := 3.0
## Thickness of the beam.
@export var pole_height := 20.0
## Left end of the beam.
@export var left := 2.0
## Room left free on the right for the sundial.
@export var right_gap := 248.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size.y = pole_top + pole_height + 4.0
	HudArt.prepare(self)
	resized.connect(queue_redraw)


## Left and right x of the beam for the current width.
func pole_span() -> Vector2:
	return Vector2(left, maxf(left + 2.0 * HudArt.BEAM_MARGIN.x, size.x - right_gap))


func _draw() -> void:
	var span := pole_span()
	var beam := Rect2(span.x, pole_top, span.y - span.x, pole_height)
	draw_rect(Rect2(beam.position + Vector2(0.0, 4.0), beam.size), Color(0.0, 0.0, 0.0, 0.3))
	HudArt.slice(self, HudArt.BEAM, beam, HudArt.BEAM_MARGIN)
