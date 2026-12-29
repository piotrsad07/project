class_name UnrollBox
extends Container
## The parchment between a scroll's two rollers. It is as tall as `share` of its child, so the
## rollers move apart while it unrolls; the child keeps its full size and is clipped.

var share: float = 1.0:
	set(value):
		share = value
		update_minimum_size()


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS


func _get_minimum_size() -> Vector2:
	var full := _child_size()
	return Vector2(full.x, full.y * share)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for child: Control in get_children():
			fit_child_in_rect(child, Rect2(0.0, 0.0, size.x, _child_size().y))


func _child_size() -> Vector2:
	return (get_child(0) as Control).get_combined_minimum_size() if get_child_count() > 0 else Vector2.ZERO
