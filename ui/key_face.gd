class_name KeyFace
extends Control
## The painted key behind a SpeedButton: wood when up, amber brass when pressed. Only draws.
## Add it as a child of the button.

const HOVER_TINT := Color(1.25, 1.2, 1.1)
const DISABLED_TINT := Color(0.6, 0.6, 0.6)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	HudArt.prepare(self)
	(get_parent() as Button).draw.connect(queue_redraw)


## Whether the button shows as pushed in.
func is_down() -> bool:
	var button := get_parent() as Button
	return button.button_pressed or button.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]


func _draw() -> void:
	var button := get_parent() as Button
	var tint := Color.WHITE
	if button.disabled:
		tint = DISABLED_TINT
	elif button.is_hovered():
		tint = HOVER_TINT
	var art := HudArt.KEY_DOWN if is_down() else HudArt.KEY
	HudArt.slice(self, art, Rect2(Vector2.ZERO, size), HudArt.KEY_MARGIN, tint)
