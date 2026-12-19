extends SceneTree
## One-off generator for ui/theme/cloth_panel.png, the 9-slice image behind every cloth panel
## (the theme's Panel / PanelContainer style). Run it again only to change the look:
##   ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://ui/theme/make_cloth_texture.gd
##
## Why an image and not a drawing script: the project theme is created before the SceneTree
## exists, and any GDScript that runs then makes the editor's debugger log
## "SceneTree::get_singleton() is null" when the game is started with F5. An image runs no code.
##
## Layout (pixels): PAD transparent room for the shadow on every side, then the panel itself.
## The theme uses texture margins PAD + CORNER and expand margins PAD, so the panel's own rect
## starts after PAD. The middle MIDDLE pixels of each edge repeat (tile-fit); MIDDLE is a whole
## number of stitch periods (dash + gap) and weave periods, so repeating it shows no seam.

const OUTPUT := "res://ui/theme/cloth_panel.png"
const PAD := 20
const CORNER := 24
const MIDDLE := 60

const FILL := Color(31.0 / 255.0, 38.0 / 255.0, 28.0 / 255.0)
const BORDER := Color(58.0 / 255.0, 42.0 / 255.0, 22.0 / 255.0)
const STITCH := Color(217.0 / 255.0, 180.0 / 255.0, 106.0 / 255.0, 0.6)
const WEAVE_LIGHT := Color(1.0, 1.0, 1.0, 0.03)
const WEAVE_DARK := Color(0.0, 0.0, 0.0, 0.14)
const SHADOW_ALPHA := 0.4

const RADIUS := 6.0
const BORDER_WIDTH := 2.0
const SHADOW_OFFSET := 8.0
const SHADOW_SIZE := 10.0
const STITCH_INSET := 7.0
const STITCH_WIDTH := 1.5
const DASH := 6.0
const GAP := 4.0
const WEAVE_SPACING := 6.0


func _initialize() -> void:
	var panel_size := float(2 * CORNER + MIDDLE)
	var image_size := 2 * PAD + 2 * CORNER + MIDDLE
	var panel := Rect2(PAD, PAD, panel_size, panel_size)
	var image := Image.create_empty(image_size, image_size, false, Image.FORMAT_RGBA8)
	for y in image_size:
		for x in image_size:
			image.set_pixel(x, y, _pixel(Vector2(x + 0.5, y + 0.5), panel))
	var error := image.save_png(ProjectSettings.globalize_path(OUTPUT))
	print("cloth texture: ", OUTPUT, " (", image_size, " px) ", "saved" if error == OK else "FAILED %d" % error)
	quit(0 if error == OK else 1)


## The colour of one pixel: shadow, then border, fill, weave and stitch painted over it.
func _pixel(point: Vector2, panel: Rect2) -> Color:
	var colour := Color(0.0, 0.0, 0.0, 0.0)
	var shadow_rect := Rect2(panel.position + Vector2(0.0, SHADOW_OFFSET), panel.size)
	var shadow_distance := _rounded_distance(point, shadow_rect, RADIUS)
	var shadow_share := 1.0 - clampf(shadow_distance / SHADOW_SIZE, 0.0, 1.0)
	colour = _over(colour, Color(0.0, 0.0, 0.0), SHADOW_ALPHA * shadow_share * shadow_share)
	var outer := panel.grow(BORDER_WIDTH)
	colour = _over(colour, BORDER, _coverage(_rounded_distance(point, outer, RADIUS + BORDER_WIDTH)))
	var inside := _coverage(_rounded_distance(point, panel, RADIUS))
	if inside <= 0.0:
		return colour
	colour = _over(colour, FILL, inside)
	var local := point - panel.position
	colour = _over(colour, WEAVE_LIGHT, WEAVE_LIGHT.a * inside * _line_share(local.x + local.y))
	colour = _over(colour, WEAVE_DARK, WEAVE_DARK.a * inside * _line_share(local.x - local.y))
	colour = _over(colour, STITCH, STITCH.a * inside * _stitch_share(point, panel.grow(-STITCH_INSET)))
	return colour


## Signed distance from a point to a rounded rectangle (negative inside).
func _rounded_distance(point: Vector2, rect: Rect2, radius: float) -> float:
	var half := rect.size * 0.5 - Vector2(radius, radius)
	var offset := (point - rect.get_center()).abs() - half
	return Vector2(maxf(offset.x, 0.0), maxf(offset.y, 0.0)).length() + minf(maxf(offset.x, offset.y), 0.0) - radius


## How much of a pixel lies inside an edge at this distance (soft one-pixel edge).
func _coverage(distance: float) -> float:
	return clampf(0.5 - distance, 0.0, 1.0)


## Share of a one-pixel-wide diagonal line (lines where `diagonal` is a multiple of the spacing).
func _line_share(diagonal: float) -> float:
	var along := fposmod(diagonal, WEAVE_SPACING)
	var distance := minf(along, WEAVE_SPACING - along) / sqrt(2.0)
	return clampf(1.0 - distance, 0.0, 1.0)


## Share of the dashed stitch line running round the edge of `rect`.
func _stitch_share(point: Vector2, rect: Rect2) -> float:
	var half_width := STITCH_WIDTH * 0.5
	var best := 0.0
	var on_rows := point.x >= rect.position.x - half_width and point.x <= rect.end.x + half_width
	var on_columns := point.y >= rect.position.y - half_width and point.y <= rect.end.y + half_width
	if on_rows and _is_dash(point.x - rect.position.x):
		for row in [rect.position.y, rect.end.y]:
			best = maxf(best, _coverage(absf(point.y - row) - half_width))
	if on_columns and _is_dash(point.y - rect.position.y):
		for column in [rect.position.x, rect.end.x]:
			best = maxf(best, _coverage(absf(point.x - column) - half_width))
	return best


func _is_dash(along: float) -> bool:
	return fposmod(along, DASH + GAP) < DASH


## Paints `paint` with strength `alpha` over `base` (normal alpha blending).
func _over(base: Color, paint: Color, alpha: float) -> Color:
	var out_alpha := alpha + base.a * (1.0 - alpha)
	if out_alpha <= 0.0:
		return Color(0.0, 0.0, 0.0, 0.0)
	var rgb := (Color(paint.r, paint.g, paint.b) * alpha + Color(base.r, base.g, base.b) * base.a * (1.0 - alpha)) / out_alpha
	return Color(rgb.r, rgb.g, rgb.b, out_alpha)
