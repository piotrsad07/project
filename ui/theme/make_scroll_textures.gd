extends SceneTree
## Draws the placeholder parchment scroll art into res://assets/ui/ (top, body, bottom).
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://ui/theme/make_scroll_textures.gd
## A file that is already there is kept, so real art put in its place is never overwritten.

const DIR := "res://assets/ui/"
## Art pixels per screen unit in the saved files (parchment_scroll.gd shows them that much
## smaller, so they stay sharp on big screens), and how much finer they are drawn first.
const DENSITY := 2
const SHARP := DENSITY * 2
## Roller: the wooden endcaps are CAP wide (the NinePatchRect margins in ParchmentScroll.tscn).
const ROLL_SIZE := Vector2i(640, 60)
const CAP := 56
## Where the edges of the wound paper layers show, counted from each end.
const SEAMS: Array[float] = [43.0, 50.0]
## Body: MARGIN is the 9-slice margin; the middle repeats every TILE pixels.
const MARGIN := 56
const TILE := 96
## Where the parchment starts from the side. 0: the carved wood lies on the paper, not beside it.
const SIDE := 0

const PAPER := Color(0.93, 0.85, 0.68)
const PAPER_DARK := Color(0.62, 0.45, 0.24)
const WOOD := Color(0.36, 0.21, 0.10)
const WOOD_DARK := Color(0.14, 0.08, 0.04)
const WOOD_LIGHT := Color(0.66, 0.45, 0.24)


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_save("scroll_top.png", _roller())
	_save("scroll_body.png", _body())
	_save("scroll_bottom.png", _roller())
	quit()


func _save(file: String, image: Image) -> void:
	if FileAccess.file_exists(DIR + file):
		print("kept ", file)
		return
	# Drawn twice too fine and shrunk, which smooths every edge.
	image.resize(int(image.get_width() / 2.0), int(image.get_height() / 2.0), Image.INTERPOLATE_BILINEAR)
	image.save_png(DIR + file)
	print("wrote ", file)


func _roller() -> Image:
	var image := Image.create_empty(ROLL_SIZE.x * SHARP, ROLL_SIZE.y * SHARP, false, Image.FORMAT_RGBA8)
	var middle := ROLL_SIZE.y * 0.5
	for x in ROLL_SIZE.x * SHARP:
		var from_end := mini(x, ROLL_SIZE.x * SHARP - 1 - x) / float(SHARP)
		var radius := 24.0   # the rolled parchment
		if from_end < 8:
			radius = 15.0 + sin(from_end / 8.0 * PI) * 5.0   # knob
		elif from_end < 13:
			radius = 12.0   # neck
		elif from_end < 26:
			radius = 29.0   # big disc
		elif from_end < 30:
			radius = 21.0   # groove
		elif from_end < 38:
			radius = 28.0   # collar
		var wood := from_end < 38
		for y in ROLL_SIZE.y * SHARP:
			var across := ((y + 0.5) / SHARP - middle) / radius
			if absf(across) > 1.0:
				continue
			# Light from above: brightest a third down, dark at both edges.
			var light := clampf(1.0 - absf(across + 0.35) * 0.85, 0.0, 1.0)
			var color: Color
			if wood:
				color = WOOD_DARK.lerp(WOOD_LIGHT, light * light)
				if int(from_end) in [8, 13, 25, 30, 37]:
					color = color.darkened(0.35)
			else:
				color = PAPER_DARK.darkened(0.35).lerp(PAPER.lightened(0.15), light)
				color = _paper_grain(color, x / float(SHARP), y / float(SHARP), from_end)
				color = _seams(color, from_end, across)
				if from_end < 42:
					color = color.darkened(0.25)   # shadow next to the collar
			color.a = clampf((1.0 - absf(across)) * radius * SHARP, 0.0, 1.0)
			image.set_pixel(x, y, color)
	return image


## The sheet's grain and sepia mottling on a roll. The middle of a roll is stretched sideways
## far less than the sheet's, so the noise is drawn out here to look the same on screen.
func _paper_grain(color: Color, x: float, y: float, from_end: float) -> Color:
	var streak := MARGIN + x / 6.0
	var mottle := clampf((_noise(streak, y, 24) - 0.4) * 1.6, 0.0, 1.0)
	var worn := clampf(1.0 - (from_end - 38.0) / 40.0, 0.0, 1.0)   # weathered toward the ends
	color = color.lerp(color * Color(0.86, 0.74, 0.55), mottle * 0.45 + worn * worn * 0.5)
	return color.darkened((_noise(streak, y, 16) - 0.5) * 0.12 + (_noise(streak, y, 4) - 0.5) * 0.09)


## The curved edges of the layers: a dark line with a lit lip beside it.
func _seams(color: Color, from_end: float, across: float) -> Color:
	for seam in SEAMS:
		var at := from_end - seam - 3.0 * (1.0 - across * across)
		if absf(at) < 0.7:
			return color.darkened(0.38)
		if at >= 0.7 and at < 1.8:
			return color.lightened(0.16)
	return color


func _body() -> Image:
	var side := MARGIN * 2 + TILE
	var image := Image.create_empty(side * SHARP, side * SHARP, false, Image.FORMAT_RGBA8)
	for py in side * SHARP:
		for px in side * SHARP:
			var x := px / float(SHARP)
			var y := py / float(SHARP)
			var inward := minf(x, side - x) - SIDE
			var edge := inward + (_noise(x, y, 8) - 0.5) * 3.0
			if edge < 0.0:
				continue
			# No grain here: the middle repeats down a long sheet and any blotch would show as bands.
			var color := PAPER.lerp(PAPER_DARK, pow(clampf(1.0 - inward / 40.0, 0.0, 1.0), 2.0))
			# The shadow the rollers throw on the paper.
			var from_roller := minf(y, side - y)
			color = color.darkened(0.4 * pow(clampf(1.0 - from_roller / 22.0, 0.0, 1.0), 2.0))
			color.a = clampf(edge * SHARP, 0.0, 1.0)
			image.set_pixel(px, py, color)
	for mirror_x: bool in [false, true]:
		# Side scrollwork: one wave per tile, so it repeats without a seam.
		for i in 800:
			var t := i / 800.0
			for tile: int in [-1, 0, 1, 2]:
				var y: float = MARGIN + tile * TILE + t * TILE
				_dot(image, Vector2(12.0 + sin(t * TAU) * 7.0, y), 2.0 + absf(cos(t * TAU)) * 2.0, mirror_x, false)
		for at: float in [0.25, 0.75]:
			for tile: int in [-1, 0, 1, 2]:
				var centre := Vector2(12.0, MARGIN + (tile + at) * TILE)
				_curl(image, centre, 9.0, 0.0 if at < 0.5 else PI, mirror_x, false)
		# Corner filigree.
		for mirror_y: bool in [false, true]:
			_curl(image, Vector2(24.0, 26.0), 15.0, PI * 0.75, mirror_x, mirror_y)
			_curl(image, Vector2(40.0, 18.0), 7.0, PI * 1.5, mirror_x, mirror_y)
			_curl(image, Vector2(15.0, 45.0), 7.0, 0.0, mirror_x, mirror_y)
	return image


## A carved spiral, thick outside and thin at the heart.
func _curl(image: Image, centre: Vector2, radius: float, start: float, mirror_x: bool, mirror_y: bool) -> void:
	for i in 320:
		var t := i / 320.0
		var angle := start + t * TAU * 1.5
		var at := centre + Vector2(cos(angle), sin(angle)) * radius * (1.0 - t * 0.8)
		_dot(image, at, lerpf(2.6, 1.0, t), mirror_x, mirror_y)


## One dab of wood: dark rim, lighter heart.
func _dot(image: Image, at: Vector2, radius: float, mirror_x: bool, mirror_y: bool) -> void:
	at *= SHARP
	radius *= SHARP
	for y in range(floori(at.y - radius), ceili(at.y + radius) + 1):
		for x in range(floori(at.x - radius), ceili(at.x + radius) + 1):
			var away := Vector2(x, y).distance_to(at) / radius
			var px := image.get_width() - 1 - x if mirror_x else x
			var py := image.get_height() - 1 - y if mirror_y else y
			if away > 1.0 or px < 0 or py < 0 or px >= image.get_width() or py >= image.get_height():
				continue
			# The same dark wood as the roller ends.
			var color := WOOD_DARK.lerp(WOOD_LIGHT, (1.0 - away) * 0.55)
			var old := image.get_pixel(px, py)
			# Keep the lighter of two overlapping dabs, so strokes stay rounded.
			if old.a < 1.0 or old.r > PAPER_DARK.r or color.r > old.r:
				image.set_pixel(px, py, color)


## Smooth noise 0..1 that repeats every TILE pixels (counted from the margin), so tiles join.
func _noise(x: float, y: float, cell: int) -> float:
	var fx := fposmod(x - MARGIN, TILE) / cell
	var fy := fposmod(y - MARGIN, TILE) / cell
	var cells := int(TILE / float(cell))
	var x0 := int(fx) % cells
	var y0 := int(fy) % cells
	var x1 := (x0 + 1) % cells
	var y1 := (y0 + 1) % cells
	var tx := smoothstep(0.0, 1.0, fx - int(fx))
	var ty := smoothstep(0.0, 1.0, fy - int(fy))
	return lerpf(lerpf(_value(x0, y0, cell), _value(x1, y0, cell), tx),
			lerpf(_value(x0, y1, cell), _value(x1, y1, cell), tx), ty)


func _value(x: int, y: int, cell: int) -> float:
	return (hash(Vector3i(x, y, cell)) % 1000) / 1000.0
