class_name GenderMarker
extends Control
## A small drawn gender sign next to a settler's name: a circle with an arrow for a man,
## a circle with a cross for a woman. Drawn with lines, so no font needs the symbols.

## True = the woman's sign. Setting it redraws.
var female: bool = false:
	set(value):
		female = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(18, 18)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _get_tooltip(_at_position: Vector2) -> String:
	return "Woman" if female else "Man"


func _draw() -> void:
	var colour := UiPalette.GENDER_FEMALE if female else UiPalette.GENDER_MALE
	var s := minf(size.x, size.y)
	var r := s * 0.24
	if female:
		var c := Vector2(size.x * 0.5, s * 0.36)
		draw_arc(c, r, 0.0, TAU, 24, colour, 2.0, true)
		draw_line(c + Vector2(0, r), c + Vector2(0, r + s * 0.34), colour, 2.0, true)
		draw_line(c + Vector2(-s * 0.14, r + s * 0.18), c + Vector2(s * 0.14, r + s * 0.18), colour, 2.0, true)
	else:
		var c := Vector2(s * 0.38, size.y - s * 0.38)
		draw_arc(c, r, 0.0, TAU, 24, colour, 2.0, true)
		var tip := Vector2(s * 0.9, size.y - s * 0.9)
		var start := c + (tip - c).normalized() * r
		draw_line(start, tip, colour, 2.0, true)
		draw_line(tip, tip + Vector2(-s * 0.26, 0), colour, 2.0, true)
		draw_line(tip, tip + Vector2(0, s * 0.26), colour, 2.0, true)
