class_name HudArt
## Draws the painted HUD art. Saved twice as big as it shows, so it stays sharp on big screens.
## The art is painted by ui/theme/make_hud_textures.gd.

const DENSITY := 2.0
const BEAM: Texture2D = preload("res://assets/ui/hud_beam.png")
const PLANK: Texture2D = preload("res://assets/ui/hud_plank.png")
const KEY: Texture2D = preload("res://assets/ui/hud_key.png")
const KEY_DOWN: Texture2D = preload("res://assets/ui/hud_key_down.png")
const CLOTH: Texture2D = preload("res://assets/ui/hud_cloth.png")
const DIAL_FRAME: Texture2D = preload("res://assets/ui/hud_dial_frame.png")
## Screen units one cloth tile covers.
const CLOTH_TILE := 64.0
const PLANK_MARGIN := Vector2(14.0, 14.0)
const KEY_MARGIN := Vector2(8.0, 8.0)
const BEAM_MARGIN := Vector2(28.0, 0.0)


## A 9-slice of `art` over `rect`; `margin` is its fixed border in screen units.
static func slice(item: CanvasItem, art: Texture2D, rect: Rect2, margin: Vector2, tint: Color = Color.WHITE) -> void:
	var box := StyleBoxTexture.new()
	box.texture = art
	box.texture_margin_left = margin.x * DENSITY
	box.texture_margin_right = margin.x * DENSITY
	box.texture_margin_top = margin.y * DENSITY
	box.texture_margin_bottom = margin.y * DENSITY
	box.modulate_color = tint
	item.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / DENSITY)
	item.draw_style_box(box, Rect2(rect.position * DENSITY, rect.size * DENSITY))
	item.draw_set_transform(Vector2.ZERO)


## Where each point falls on the repeating cloth.
static func cloth_uvs(points: PackedVector2Array) -> PackedVector2Array:
	var uvs := PackedVector2Array()
	for point in points:
		uvs.append(point / CLOTH_TILE)
	return uvs


## Smooth, mipmapped and repeating: what every script that draws this art needs.
static func prepare(item: CanvasItem) -> void:
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	item.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
