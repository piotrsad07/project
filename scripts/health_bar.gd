class_name HealthBar
extends Node3D
## A small bar over a unit's head, always facing the camera.

const SIZE := Vector2i(72, 16)
const PIXEL_SIZE := 0.012
const BACK := Color(0.1, 0.07, 0.05)
const HIGH := Color(0.36, 0.72, 0.29)
const LOW := Color(0.85, 0.24, 0.18)

static var _white: ImageTexture
var _fill: Sprite3D


static func create() -> HealthBar:
	var bar := HealthBar.new()
	bar.name = "HealthBar"
	bar._add_part(SIZE, BACK, 10)
	bar._fill = bar._add_part(SIZE - Vector2i(4, 4), HIGH, 11)
	bar.visible = false
	return bar


## `share` is health left, 0 to 1; `low` turns the bar red.
func show_share(share: float, low: bool) -> void:
	var width := maxf(roundf((SIZE.x - 4) * clampf(share, 0.0, 1.0)), 1.0)
	_fill.region_rect = Rect2(0, 0, width, SIZE.y - 4)
	_fill.offset.x = (width - (SIZE.x - 4)) / 2.0   # it empties from the right
	_fill.modulate = LOW if low else HIGH


func _add_part(size: Vector2i, colour: Color, priority: int) -> Sprite3D:
	if _white == null:
		var image := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	var part := Sprite3D.new()
	PhotoMode.mark_overlay(part)
	part.texture = _white
	part.region_enabled = true
	part.region_rect = Rect2(Vector2.ZERO, size)
	part.modulate = colour
	part.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	part.no_depth_test = true
	part.render_priority = priority
	part.pixel_size = PIXEL_SIZE
	add_child(part)
	return part
