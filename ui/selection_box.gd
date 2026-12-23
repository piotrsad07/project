class_name SelectionBox
extends Control
## The rectangle drawn while the player drags a box over settlers. View only.

const FILL_ALPHA := 0.12
const BORDER_WIDTH := 2.0

var _rect := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func show_rect(rect: Rect2) -> void:
	_rect = rect
	visible = true
	queue_redraw()


func _draw() -> void:
	draw_rect(_rect, Color(UiPalette.GOLD_TEXT, FILL_ALPHA))
	draw_rect(_rect, UiPalette.GOLD_TEXT, false, BORDER_WIDTH)
