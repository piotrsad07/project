class_name SettlerPortrait
extends Control
## The oval portrait at the top of the settler panel, drawn with shapes (a placeholder until
## painted portraits exist). A man has short hair and a beard; a woman has long hair, a fringe
## and a dress. The hair colour comes from the name, so each settler always looks the same.

## True = the woman's portrait. Setting it redraws.
var female: bool = false:
	set(value):
		female = value
		queue_redraw()
## Picks the hair colour (the settler's name). Setting it redraws.
var look_seed: String = "":
	set(value):
		look_seed = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(80, 92)


func _draw() -> void:
	var c := size * 0.5
	var radii := size * 0.5 - Vector2(3, 3)
	draw_colored_polygon(_ellipse(c, radii, 0.0, TAU), UiPalette.PORTRAIT_BACK)
	var hair := _hair_colour()
	var head_c := c + Vector2(0, -radii.y * 0.12)
	var head_r := Vector2(radii.x * 0.36, radii.y * 0.36)
	if female:
		_draw_long_hair(head_c, head_r, hair, c, radii)
	_draw_body(c, radii)
	draw_colored_polygon(_ellipse(head_c, head_r, 0.0, TAU), UiPalette.PORTRAIT_SKIN)
	if female:
		_draw_fringe(head_c, head_r, hair)
	else:
		_draw_short_hair(head_c, head_r, hair)
	_draw_face(head_c, head_r, hair)
	var frame := _ellipse(c, radii, 0.0, TAU)
	frame.append(frame[0])
	draw_polyline(frame, UiPalette.PORTRAIT_FRAME, 3.0, true)


## Shoulders: the bottom of the frame oval, under a rounded top.
func _draw_body(c: Vector2, radii: Vector2) -> void:
	var points := _ellipse(c, radii, deg_to_rad(25.0), deg_to_rad(155.0))
	var top := c + Vector2(0, radii.y * 0.62)
	points.append_array(_ellipse(top, Vector2(radii.x * 0.82, radii.y * 0.32), PI + deg_to_rad(10.0), TAU - deg_to_rad(10.0)))
	var colour := UiPalette.PORTRAIT_DRESS if female else UiPalette.PORTRAIT_TUNIC
	draw_colored_polygon(points, colour)
	var neck := c + Vector2(0, radii.y * 0.3)
	draw_colored_polygon(_ellipse(neck, Vector2(radii.x * 0.13, radii.y * 0.12), 0.0, TAU), UiPalette.PORTRAIT_SKIN_SHADE)


func _draw_short_hair(head_c: Vector2, head_r: Vector2, hair: Color) -> void:
	var cap := _ellipse(head_c, head_r * Vector2(1.08, 1.1), PI + deg_to_rad(5.0), TAU - deg_to_rad(5.0))
	cap.append(head_c + Vector2(head_r.x * 0.9, -head_r.y * 0.2))
	cap.append(head_c + Vector2(-head_r.x * 0.9, -head_r.y * 0.2))
	draw_colored_polygon(cap, hair)
	# Beard round the chin and a moustache.
	var beard := _ellipse(head_c, head_r * Vector2(1.0, 1.05), deg_to_rad(20.0), deg_to_rad(160.0))
	beard.append(head_c + Vector2(-head_r.x * 0.5, head_r.y * 0.42))
	beard.append(head_c + Vector2(head_r.x * 0.5, head_r.y * 0.42))
	draw_colored_polygon(beard, hair.lightened(0.12))


func _draw_long_hair(head_c: Vector2, head_r: Vector2, hair: Color, c: Vector2, radii: Vector2) -> void:
	var back := _ellipse(head_c, head_r * Vector2(1.25, 1.2), PI, TAU)
	back.append(Vector2(head_c.x + head_r.x * 1.35, c.y + radii.y * 0.55))
	back.append(Vector2(head_c.x - head_r.x * 1.35, c.y + radii.y * 0.55))
	draw_colored_polygon(back, hair)


func _draw_fringe(head_c: Vector2, head_r: Vector2, hair: Color) -> void:
	var fringe := _ellipse(head_c, head_r * Vector2(1.1, 1.12), PI + deg_to_rad(5.0), TAU - deg_to_rad(5.0))
	fringe.append(head_c + Vector2(head_r.x * 0.95, -head_r.y * 0.05))
	fringe.append(head_c + Vector2(0, -head_r.y * 0.45))
	fringe.append(head_c + Vector2(-head_r.x * 0.95, -head_r.y * 0.05))
	draw_colored_polygon(fringe, hair)


func _draw_face(head_c: Vector2, head_r: Vector2, _hair: Color) -> void:
	var eye_y := head_c.y + head_r.y * 0.05
	for side in [-1.0, 1.0]:
		draw_circle(Vector2(head_c.x + side * head_r.x * 0.38, eye_y), maxf(1.5, head_r.x * 0.09), UiPalette.PORTRAIT_INK)
	var mouth_y := head_c.y + head_r.y * 0.5
	if female:
		draw_arc(Vector2(head_c.x, mouth_y - head_r.y * 0.12), head_r.x * 0.22, deg_to_rad(30.0), deg_to_rad(150.0), 10, UiPalette.PORTRAIT_LIPS, 2.0, true)
		for side in [-1.0, 1.0]:
			draw_circle(Vector2(head_c.x + side * head_r.x * 0.6, head_c.y + head_r.y * 0.32), head_r.x * 0.12, Color(UiPalette.PORTRAIT_LIPS, 0.25))
	else:
		draw_line(Vector2(head_c.x - head_r.x * 0.25, mouth_y), Vector2(head_c.x + head_r.x * 0.25, mouth_y), UiPalette.PORTRAIT_SKIN_SHADE, 2.0, true)


func _hair_colour() -> Color:
	var fair := look_seed.hash() % 2 == 1
	return UiPalette.PORTRAIT_HAIR_FAIR if fair else UiPalette.PORTRAIT_HAIR_DARK


## Points on an ellipse from one angle to another (0 = right, PI/2 = down).
static func _ellipse(centre: Vector2, radii: Vector2, from_angle: float, to_angle: float, steps: int = 32) -> PackedVector2Array:
	var points := PackedVector2Array()
	var full := is_equal_approx(to_angle - from_angle, TAU)
	for i in (steps if full else steps + 1):
		var a := lerpf(from_angle, to_angle, float(i) / steps)
		points.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return points
