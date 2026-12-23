class_name FloatingLabel
extends Label3D
## A line of text floating above the map, the same size at every zoom and always on top.


func _init() -> void:
	PhotoMode.mark_overlay(self)
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	render_priority = 10   # above the settlers' name tags
	outline_render_priority = 9
	fixed_size = true
	pixel_size = 0.001
	font_size = 34
	outline_size = 8
	modulate = UiPalette.LIGHT_TEXT
	outline_modulate = UiPalette.CLOTH
