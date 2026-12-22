class_name HousePicture
extends Control
## The small picture on a build card: a house (walls plus a roof in the building's colour),
## a strip of road, a broken roof for Demolish, or a stump for Clear land. Only draws, knows no rules.

enum Shape { HOUSE, ROAD, DEMOLISH, STUMP }

const PICTURE_SIZE := Vector2(46.0, 34.0)

var shape: Shape = Shape.HOUSE
## Roof colour of a house, or the colour of the road strip.
var tint: Color = Color(0.8, 0.7, 0.5)


func _init() -> void:
	custom_minimum_size = PICTURE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Sets what to draw and redraws.
func show_picture(new_shape: Shape, new_tint: Color = Color.WHITE) -> void:
	shape = new_shape
	tint = new_tint
	queue_redraw()


func _draw() -> void:
	match shape:
		Shape.ROAD:
			_draw_road()
		Shape.DEMOLISH:
			_draw_demolish()
		Shape.STUMP:
			_draw_stump()
		_:
			_draw_house(tint)


func _draw_house(roof: Color) -> void:
	var wall := Rect2(8.0, 16.0, 30.0, 16.0)
	draw_rect(wall, UiPalette.HOUSE_WALL)
	draw_rect(wall, UiPalette.HOUSE_OUTLINE, false, 2.0)
	var roof_points := PackedVector2Array([Vector2(4.0, 17.0), Vector2(23.0, 3.0), Vector2(42.0, 17.0)])
	draw_colored_polygon(roof_points, roof)
	draw_polyline(PackedVector2Array([roof_points[0], roof_points[1], roof_points[2], roof_points[0]]), UiPalette.HOUSE_OUTLINE, 2.0)


func _draw_road() -> void:
	var strip := Rect2(2.0, 12.0, 42.0, 10.0)
	draw_rect(strip, tint)
	draw_rect(strip, UiPalette.HOUSE_OUTLINE, false, 2.0)


func _draw_stump() -> void:
	var trunk := Rect2(14.0, 14.0, 18.0, 17.0)
	draw_rect(trunk, UiPalette.HOUSE_WALL)
	draw_rect(trunk, UiPalette.HOUSE_OUTLINE, false, 2.0)
	draw_line(Vector2(6.0, 31.0), Vector2(40.0, 31.0), UiPalette.HOUSE_OUTLINE, 2.0)
	draw_line(Vector2(14.0, 14.0), Vector2(32.0, 14.0), UiPalette.WAX, 4.0)


func _draw_demolish() -> void:
	draw_line(Vector2(10.0, 6.0), Vector2(36.0, 30.0), UiPalette.WAX, 5.0)
	draw_line(Vector2(36.0, 6.0), Vector2(10.0, 30.0), UiPalette.WAX, 5.0)
