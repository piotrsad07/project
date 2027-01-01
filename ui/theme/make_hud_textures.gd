extends SceneTree
## Paints the HUD art into res://assets/ui/: beam, plank, cloth, speed keys and dial frame.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://ui/theme/make_hud_textures.gd
## A file that is already there is kept, so real art put in its place is never overwritten.

const DIR := "res://assets/ui/"
const INK := Color(0.11, 0.06, 0.03)
const OAK_DARK := Color(0.27, 0.15, 0.07)
const OAK_LIGHT := Color(0.58, 0.38, 0.19)
const BRASS_DARK := Color(0.42, 0.28, 0.08)
const BRASS := Color(0.76, 0.58, 0.22)
const BRASS_LIGHT := Color(1.0, 0.89, 0.56)
const IRON := Color(0.23, 0.22, 0.21)

const BEAM := Vector2(512, 22)
const BEAM_CAP := 26.0
const PLANK := Vector2(48, 48)
const KEY := Vector2(32, 32)
const CLOTH := Vector2(64, 64)
## The dial frame: its size in screen units and where the dial's centre sits in it.
const DIAL := Vector2(168, 93)
const DIAL_CENTRE := Vector2(84, 83)

var _noise := FastNoiseLite.new()


func _init() -> void:
	_noise.seed = 7
	_noise.frequency = 1.0
	DirAccess.make_dir_recursive_absolute(DIR)
	_save("hud_beam.png", BEAM, 2, _beam)
	_save("hud_plank.png", PLANK, 2, _plank)
	_save("hud_key.png", KEY, 2, _key_up)
	_save("hud_key_down.png", KEY, 2, _key_down)
	_save("hud_cloth.png", CLOTH, 2, _cloth)
	_save("hud_dial_frame.png", DIAL, 7, _dial_frame)
	quit()


## `paint` gives the colour at a point in screen units. Painted twice too fine and shrunk,
## which smooths every edge; `density` is pixels per screen unit in the saved file.
func _save(file: String, units: Vector2, density: int, paint: Callable) -> void:
	if FileAccess.file_exists(DIR + file):
		print("kept ", file)
		return
	var fine := density * 2
	var size := Vector2i(units) * fine
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			image.set_pixel(x, y, paint.call(Vector2(x + 0.5, y + 0.5) / fine))
	image.resize(int(size.x / 2.0), int(size.y / 2.0), Image.INTERPOLATE_BILINEAR)
	image.fix_alpha_edges()
	image.save_png(DIR + file)
	print("wrote ", file)


## Distance to the edge of a rounded rectangle: negative inside.
func _box(p: Vector2, rect: Rect2, radius: float) -> float:
	var q := (p - rect.get_center()).abs() - rect.size / 2.0 + Vector2(radius, radius)
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - radius


## Oak with long grain along x.
func _oak(p: Vector2) -> Color:
	var warp := _noise.get_noise_2d(p.x * 0.03, p.y * 0.12)
	var ring := 0.5 + 0.5 * sin(p.y * 1.3 + warp * 9.0)
	var fleck := _noise.get_noise_2d(p.x * 0.12, p.y * 1.1)
	var color := OAK_DARK.lerp(OAK_LIGHT, clampf(0.35 + ring * 0.4 + fleck * 0.45, 0.0, 1.0))
	return color.darkened(0.3) if ring < 0.08 else color


## Hammered metal: dimples over a light-to-dark fall.
func _metal(p: Vector2, base: Color, share_down: float) -> Color:
	var color := base.lightened(0.35 * (1.0 - share_down)).darkened(0.3 * share_down)
	var dent := _noise.get_noise_2d(p.x * 0.45, p.y * 0.45)
	return color.lightened(dent * 0.35) if dent > 0.0 else color.darkened(-dent * 0.35)


func _rivet(p: Vector2, centre: Vector2, radius: float, under: Color) -> Color:
	var away := p.distance_to(centre)
	if away > radius + 0.9:
		return under
	if away > radius:
		return INK
	var lit := clampf(1.0 - p.distance_to(centre - Vector2(radius, radius) * 0.35) / radius, 0.0, 1.0)
	return BRASS_DARK.lerp(BRASS_LIGHT, lit)


## Ink outline, a warm lit top lip and a shaded bottom lip. `d` is from `_box`.
func _bevel(color: Color, p: Vector2, d: float, size: Vector2) -> Color:
	if d > 0.0:
		return Color(INK, 0.0)
	if d > -1.1:
		return INK
	if d > -3.0:
		return color.lerp(Color(1.0, 0.85, 0.55), 0.4) if p.y < size.y * 0.5 else color.darkened(0.45)
	return color


func _beam(p: Vector2) -> Color:
	var color := _oak(p)
	var end := minf(p.x, BEAM.x - p.x)
	var down := p.y / BEAM.y
	if end < BEAM_CAP:
		color = _metal(p, BRASS if end < 14.0 else IRON, down)
		if absf(end - 14.0) < 0.8 or end > BEAM_CAP - 1.0:
			color = INK
		var rivet_x := 20.0 if p.x < BEAM.x * 0.5 else BEAM.x - 20.0
		color = _rivet(p, Vector2(rivet_x, BEAM.y * 0.5), 2.6, color)
	elif absf(down - 0.62) < 0.025:
		color = color.darkened(0.4)   # the carved groove
	return _bevel(color, p, _box(p, Rect2(Vector2.ZERO, BEAM), 6.0), BEAM)


func _plank(p: Vector2) -> Color:
	var color := _oak(p)
	var corner := p.min(PLANK - p)
	var reach := corner.x + corner.y
	if reach < 13.0:
		color = INK if reach > 11.8 else _metal(p, BRASS, p.y / PLANK.y)
		var at := Vector2(4.6 if p.x < 24.0 else PLANK.x - 4.6, 4.6 if p.y < 24.0 else PLANK.y - 4.6)
		color = _rivet(p, at, 1.7, color)
	return _bevel(color, p, _box(p, Rect2(Vector2.ZERO, PLANK), 5.0), PLANK)


func _key_up(p: Vector2) -> Color:
	var d := _box(p, Rect2(Vector2.ZERO, KEY), 6.0)
	var color := _oak(p).darkened(0.25)
	if d > -2.6:
		color = _metal(p, BRASS_DARK, p.y / KEY.y)
	if d <= 0.0 and p.y > KEY.y - 4.0:
		color = color.darkened(0.55)   # the key's front face: it stands up
	return _bevel(color, p, d, KEY)


func _key_down(p: Vector2) -> Color:
	var d := _box(p, Rect2(Vector2.ZERO, KEY), 6.0)
	if d > 0.0:
		return Color(INK, 0.0)
	if d > -1.1:
		return INK
	var color := _metal(p, Color(0.95, 0.68, 0.22), p.y / KEY.y * 0.4)
	color = color.darkened(0.45 * clampf(1.0 - p.y / 6.0, 0.0, 1.0))   # sunk: shadow from above
	return BRASS_DARK if d > -2.2 else color


## Grey woven cloth, tinted by the script that draws it. Repeats without a seam.
func _cloth(p: Vector2) -> Color:
	var over := (int(p.x / 2.0) + int(p.y / 2.0)) % 2 == 0
	var thread := sin((p.y if over else p.x) * PI)
	var fold := sin(p.x / CLOTH.x * TAU * 2.0) * 0.04
	var slub := sin(p.x * TAU * 7.0 / CLOTH.x) * sin(p.y * TAU * 5.0 / CLOTH.y) * 0.025
	var value := clampf(0.9 + thread * thread * 0.09 - (0.05 if over else 0.0) + fold + slub, 0.0, 1.0)
	return Color(value, value, value)


## The carved arch around the sundial and the beam it stands on, with a brass rim.
func _dial_frame(p: Vector2) -> Color:
	var from := p - DIAL_CENTRE
	var radius := from.length()
	var base := _box(p, Rect2(1.0, DIAL_CENTRE.y - 3.0, DIAL.x - 2.0, 12.0), 4.0)
	if base <= 0.0:
		var plank := _oak(p)
		for x: float in [8.0, DIAL.x - 8.0]:
			plank = _rivet(p, Vector2(x, DIAL_CENTRE.y + 3.0), 2.4, plank)
		return _bevel(plank, p, base, Vector2(DIAL.x, (DIAL_CENTRE.y + 3.0) * 2.0))
	if from.y > 0.0 or radius < 66.0 or radius > 81.0:
		return Color(INK, 0.0)
	if radius < 67.0 or radius > 80.0:
		return INK
	if radius < 70.5:
		return _metal(p, BRASS, (radius - 67.0) / 3.5)
	# Grain that follows the arch.
	var angle := from.angle()
	var wood := _oak(Vector2(angle * 75.0, radius))
	if fposmod(angle, PI / 8.0) < 0.012:
		wood = INK
	if radius > 77.5:
		wood = wood.lerp(Color(1.0, 0.85, 0.55), 0.35)
	return _rivet(p, DIAL_CENTRE + Vector2(0.0, -75.0), 3.0, wood)
