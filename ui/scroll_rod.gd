class_name ScrollRod
extends Control
## One wooden rod of the parchment scroll: a rounded bar with a gradient and a drop shadow,
## and a gold cap sticking out at each end. Drawn in code with UiPalette colours.

const ROD_HEIGHT := 24.0
const CAP_RADIUS := 13.0
const CAP_OUT := 18.0
const SHADOW_DROP := 6.0
const CORNER_STEPS := 6


func _init() -> void:
	custom_minimum_size = Vector2(0.0, ROD_HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, Vector2(size.x, ROD_HEIGHT))
	var outline := _rounded_outline(rect, ROD_HEIGHT * 0.5)
	draw_colored_polygon(_moved(outline, Vector2(0.0, SHADOW_DROP)), UiPalette.ROD_SHADOW)
	draw_polygon(outline, _gradient_colors(outline))
	_draw_cap(Vector2(CAP_RADIUS - CAP_OUT, ROD_HEIGHT * 0.5))
	_draw_cap(Vector2(size.x + CAP_OUT - CAP_RADIUS, ROD_HEIGHT * 0.5))


func _rounded_outline(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var centres := [
		[Vector2(rect.end.x - radius, rect.position.y + radius), -PI * 0.5],
		[Vector2(rect.end.x - radius, rect.end.y - radius), 0.0],
		[Vector2(rect.position.x + radius, rect.end.y - radius), PI * 0.5],
		[Vector2(rect.position.x + radius, rect.position.y + radius), PI],
	]
	for corner in centres:
		for step in CORNER_STEPS + 1:
			var angle: float = corner[1] + (PI * 0.5) * float(step) / float(CORNER_STEPS)
			points.append((corner[0] as Vector2) + Vector2(cos(angle), sin(angle)) * radius)
	return points


func _moved(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(point + offset)
	return result


## Top -> mid (70 %) -> bottom colour by height, like the mockup's linear gradient.
func _gradient_colors(points: PackedVector2Array) -> PackedColorArray:
	var colors := PackedColorArray()
	for point in points:
		var share := clampf(point.y / ROD_HEIGHT, 0.0, 1.0)
		if share < 0.7:
			colors.append(UiPalette.ROD_TOP.lerp(UiPalette.ROD_MID, share / 0.7))
		else:
			colors.append(UiPalette.ROD_MID.lerp(UiPalette.ROD_BOTTOM, (share - 0.7) / 0.3))
	return colors


## A gold knob: dark disc, then smaller lighter discs moving toward the top left light.
func _draw_cap(centre: Vector2) -> void:
	draw_circle(centre, CAP_RADIUS, UiPalette.KNOB_DARK)
	draw_circle(centre + Vector2(-2.0, -2.0), CAP_RADIUS * 0.8, UiPalette.KNOB_MID)
	draw_circle(centre + Vector2(-4.0, -4.0), CAP_RADIUS * 0.4, UiPalette.KNOB_LIGHT)
