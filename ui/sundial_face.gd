class_name SundialFace
extends Control
## The half dial of the clock: a sky gradient in a carved frame with a brass rim, tick marks and a sun that travels from the
## left horizon (sunrise) to the right horizon (sunset). Only draws; the clock panel feeds it.

const DIAL_SIZE := Vector2(150.0, 86.0)
const CENTRE := Vector2(75.0, 79.0)
const RADIUS := 70.0
const SUN_RADIUS := 10.0
const SUN_ORBIT := 54.0
const NIGHT_SKY := Color("#16203a")
const NIGHT_MIX := 0.65
const TICK_COUNT := 12
## The painted frame: its size and where the dial's centre sits in it (as make_hud_textures.gd paints it).
const FRAME_SIZE := Vector2(168.0, 93.0)
const FRAME_CENTRE := Vector2(84.0, 83.0)

var hour: float = 12.0
var sunrise: float = 6.0
var sunset: float = 20.0


func _init() -> void:
	custom_minimum_size = DIAL_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudArt.prepare(self)


## The sun's angle on the dial in radians: PI at sunrise (left), PI / 2 at the middle of the day,
## 0 at sunset (right). Clamped, so before sunrise it stays at PI and after sunset at 0.
static func sun_angle(hour_of_day: float, sunrise_hour: float, sunset_hour: float) -> float:
	var span := sunset_hour - sunrise_hour
	if span <= 0.0:
		return PI / 2.0
	var share := clampf((hour_of_day - sunrise_hour) / span, 0.0, 1.0)
	return PI * (1.0 - share)


static func is_night(hour_of_day: float, sunrise_hour: float, sunset_hour: float) -> bool:
	return hour_of_day < sunrise_hour or hour_of_day > sunset_hour


func set_time(hour_of_day: float, sunrise_hour: float, sunset_hour: float) -> void:
	hour = hour_of_day
	sunrise = sunrise_hour
	sunset = sunset_hour
	queue_redraw()


## Where the sun is, in this control's own coordinates.
func sun_position() -> Vector2:
	var angle := sun_angle(hour, sunrise, sunset)
	return CENTRE + Vector2(cos(angle), -sin(angle)) * SUN_ORBIT


func _draw() -> void:
	var night := is_night(hour, sunrise, sunset)
	_draw_sky(night)
	_draw_ticks()
	if not night:
		_draw_sun()
	# Last, so the wood hides whatever of the sky and sun reaches past the opening.
	draw_texture_rect(HudArt.DIAL_FRAME, Rect2(CENTRE - FRAME_CENTRE, FRAME_SIZE), false)


func _draw_sky(night: bool) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	for i in range(25):
		var angle := PI + PI * float(i) / 24.0
		points.append(CENTRE + Vector2(cos(angle), sin(angle)) * RADIUS)
		colours.append(_sky_colour(points[i].y, night))
	points.append(CENTRE)
	colours.append(_sky_colour(CENTRE.y, night))
	draw_polygon(points, colours)


func _sky_colour(y: float, night: bool) -> Color:
	var share := clampf((y - (CENTRE.y - RADIUS)) / RADIUS, 0.0, 1.0)
	var colour := UiPalette.SKY_TOP.lerp(UiPalette.SKY_BOTTOM, share)
	if night:
		colour = colour.lerp(NIGHT_SKY, NIGHT_MIX)
	return colour


func _draw_ticks() -> void:
	var colour := Color(UiPalette.DIAL_DARK, 0.6)
	for i in range(1, TICK_COUNT):
		var angle := PI * float(i) / float(TICK_COUNT)
		var direction := Vector2(cos(angle), -sin(angle))
		draw_line(CENTRE + direction * (RADIUS - 9.0), CENTRE + direction * (RADIUS - 3.0), colour, 2.0)


func _draw_sun() -> void:
	var sun := sun_position()
	draw_line(CENTRE, sun, UiPalette.DIAL_DARK, 2.0)
	draw_circle(sun, SUN_RADIUS, UiPalette.SUN)
	draw_arc(sun, SUN_RADIUS, 0.0, TAU, 24, UiPalette.SUN_EDGE, 2.0, true)
