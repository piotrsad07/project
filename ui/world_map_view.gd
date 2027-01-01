class_name WorldMapView
extends Control
## The drawn world map: ink land on parchment (world_map.gdshader, from one pixel a tile made by
## the map generator), with compass roses, the owned cells, the neighbour villages and the paths
## to them. The wheel zooms, dragging moves, and a click picks a world cell.

signal cell_clicked(cell: Vector2i)

## What the shader reads for each kind of ground: water, trees, rock, ford.
const MARKS := {
	MapData.Tile.TREE: Color(0, 1, 0, 0), MapData.Tile.STONE: Color(0, 0, 0.5, 0),
	MapData.Tile.MOUNTAIN: Color(0, 0, 1, 0), MapData.Tile.WATER: Color(1, 0, 0, 0),
	MapData.Tile.FORD: Color(1, 0, 0, 1),
}
const INK := Color(0.24, 0.14, 0.07)
const FAINT_INK := Color(0.34, 0.22, 0.12, 0.28)
const RED_INK := Color(0.62, 0.16, 0.08)
const PAPER := Color(0.93, 0.85, 0.66)
## Made-up lettering and compass roses, placed in world cells so they move with the land.
const LETTERING: Dictionary[String, Vector2] = {
	"THE  OLD  MARCH": Vector2(-1.3, -0.75), "THORNWOOD  REACHES": Vector2(1.4, -0.35),
	"HERE  BE  WOLVES": Vector2(-0.6, 1.7), "THE  NORTHERN  WILDS": Vector2(0.5, -2.2),
}
const ROSES: Array[Vector2] = [Vector2(-1.9, 0.9), Vector2(2.4, 1.1), Vector2(1.6, -1.9)]
const ZOOM_STEP := 1.2
## Pixels the mouse may move and still count as a click.
const CLICK_SLACK := 6.0

## How many world cells are drawn each way from the start cell.
@export_range(1, 8) var reach: int = 3
@export_range(0.5, 40.0) var min_zoom: float = 1.0
@export_range(0.5, 40.0) var max_zoom: float = 16.0

## Pixels per tile (0 = not set yet) and where world tile 0, 0 is drawn.
var zoom: float = 0.0
var pan: Vector2
var selected: Variant = null
## Set by the panel; none = no outposts drawn.
var caravans: CaravanSystem
var _state: GameState
var _land: ImageTexture
var _paper := ColorRect.new()
var _pressed: bool = false
var _dragged: float = 0.0


func setup(state: GameState) -> void:
	_state = state
	clip_contents = true
	_land = null
	if _paper.material == null:
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://ui/world_map.gdshader")
		_paper.material = ink
		_paper.show_behind_parent = true
		_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_paper)
		_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


## True if this cell is part of the drawn area.
func covers(cell: Vector2i) -> bool:
	return maxi(absi(cell.x), absi(cell.y)) <= reach


func cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - pan) / zoom / Vector2(_cell_size())).floor())


func _cell_size() -> Vector2i:
	return Vector2i(_state.map_settings.width, _state.map_settings.height)


## Centres the start cell with about three cells from top to bottom.
func _centre() -> void:
	zoom = clampf(size.y / (_cell_size().y * 3.0), min_zoom, max_zoom)
	pan = size / 2.0 - Vector2(_cell_size()) / 2.0 * zoom


func zoom_by(factor: float, around: Vector2) -> void:
	var next := clampf(zoom * factor, min_zoom, max_zoom)
	pan = around - (around - pan) * (next / zoom)
	zoom = next
	queue_redraw()


func _draw() -> void:
	if _state == null or _state.map_settings == null or size.y <= 0.0:
		return
	if zoom <= 0.0:
		_centre()
	_update_paper()
	var cell_size := Vector2(_cell_size())
	for spot in ROSES:
		_draw_rose(pan + spot * cell_size * zoom)
	_draw_lettering(cell_size)
	_draw_paths(cell_size)
	for cell in _state.world.owned_cells():
		_draw_dashes(Rect2(pan + Vector2(cell) * cell_size * zoom, cell_size * zoom), RED_INK)
	if selected != null:
		var picked := Rect2(pan + Vector2(selected) * cell_size * zoom, cell_size * zoom)
		draw_rect(picked.grow(-3.0), INK, false, 2.0)
		draw_rect(picked.grow(-8.0), INK, false, 1.0)
	_draw_places(cell_size)
	_draw_caravans(cell_size)


func _update_paper() -> void:
	var tiles := Vector2(_cell_size() * (reach * 2 + 1))
	if _land == null:
		_land = ImageTexture.create_from_image(land_image())
	var shader := _paper.material as ShaderMaterial
	shader.set_shader_parameter(&"land", _land)
	shader.set_shader_parameter(&"first_tile", Vector2(_cell_size() * -reach))
	shader.set_shader_parameter(&"land_tiles", tiles)
	shader.set_shader_parameter(&"rect_size", size)
	shader.set_shader_parameter(&"pan", pan)
	shader.set_shader_parameter(&"zoom", zoom)


## The whole drawn area, one pixel a tile, in the colours of MARKS.
func land_image() -> Image:
	var cell_size := _cell_size()
	var side := reach * 2 + 1
	var image := Image.create_empty(cell_size.x * side, cell_size.y * side, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for row in side:
		for column in side:
			var settings := _state.map_settings.duplicate() as MapSettings
			settings.world_cell = Vector2i(column - reach, row - reach)
			var land := MapGenerator.preview(settings)
			var corner := Vector2i(column, row) * cell_size
			for y in land.height:
				for x in land.width:
					var tile := land.get_tile(x, y)
					if MARKS.has(tile):
						image.set_pixel(corner.x + x, corner.y + y, MARKS[tile])
	return image


## A compass rose with thin sailing lines running out of it.
func _draw_rose(at: Vector2) -> void:
	for i in 16:
		draw_line(at, at + Vector2.from_angle(i * TAU / 16.0) * 2000.0, Color(FAINT_INK, 0.16), 1.0, true)
	for radius: float in [30.0, 46.0, 50.0]:
		draw_arc(at, radius, 0.0, TAU, 48, Color(INK, 0.45), 1.0, true)
	for i in 8:
		var long := 60.0 if i % 2 == 0 else 38.0
		var way := Vector2.from_angle(i * TAU / 8.0 - PI / 2.0)
		var across := way.orthogonal() * 7.0
		var tip := at + way * long
		draw_colored_polygon(PackedVector2Array([at, at + way * 14.0 + across, tip]), Color(INK, 0.75))
		draw_polyline(PackedVector2Array([at, at + way * 14.0 - across, tip]), Color(INK, 0.75), 1.0, true)
	_draw_text(at + Vector2(0, -66), "N", 18, Color(INK, 0.75), 0)


func _draw_lettering(cell_size: Vector2) -> void:
	for text in LETTERING:
		_draw_text(pan + LETTERING[text] * cell_size * zoom, text, 24, FAINT_INK, 0)


## Red dotted roads.
func _draw_paths(cell_size: Vector2) -> void:
	for place in _state.region.living():
		if place.hamlet:
			continue
		var line := RegionPaths.points(place, cell_size)
		var gone := 0.0
		for i in line.size() - 1:
			var from := pan + line[i] * zoom
			var to := pan + line[i + 1] * zoom
			var length := from.distance_to(to)
			while gone < length:
				draw_circle(from.move_toward(to, gone), 2.2, RED_INK, true, -1.0, true)
				gone += 9.0
			gone -= length


func _draw_dashes(rect: Rect2, color: Color) -> void:
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 2.0, 10.0)


## Little ink houses and names, the same size at every zoom. A red cross marks your village.
func _draw_places(cell_size: Vector2) -> void:
	var home := pan + (Vector2(_state.region.home) + Vector2(0.5, 0.5)) * cell_size * zoom
	for way: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		draw_line(home - way * 11.0, home + way * 11.0, RED_INK, 6.0, true)
	var identity := _state.identity
	var flag := Rect2(home + Vector2(-13, -52), Vector2(26, 38))
	draw_colored_polygon(PackedVector2Array([flag.position, Vector2(flag.end.x, flag.position.y), flag.end,
			Vector2(flag.get_center().x, flag.end.y - 7), Vector2(flag.position.x, flag.end.y)]),
			VillageBanner.CHOICES.cloth(identity.cloth))
	draw_rect(Rect2(flag.position, Vector2(flag.size.x, 4)), VillageBanner.CHOICES.trim(identity.trim))
	draw_texture_rect(VillageBanner.CHOICES.emblem(identity.emblem), Rect2(flag.position + Vector2(3, 7), Vector2(20, 20)), false)
	_draw_text(home + Vector2(0, 30), identity.village_name, 20, RED_INK, 6)
	for place in _state.region.places:
		var at := pan + (Vector2(place.cell) * cell_size + Vector2(place.spot)) * zoom
		if not place.alive():
			_draw_ruin(at)
			_draw_text(at + Vector2(0, 28), "%s (ruins)" % place.name, 18, INK, 6)
		else:
			for offset: Vector2 in ([Vector2(0, 0)] if place.hamlet else [Vector2(-11, 3), Vector2(10, 5), Vector2(0, -6)]):
				_draw_house(at + offset)
			_draw_text(at + Vector2(0, 28), place.name, 18, INK, 6)


func _draw_house(at: Vector2) -> void:
	var shape := PackedVector2Array([at + Vector2(-6, 6), at + Vector2(-6, -2), at + Vector2(0, -9),
			at + Vector2(6, -2), at + Vector2(6, 6)])
	draw_colored_polygon(shape, PAPER)
	shape.append(shape[0])
	draw_polyline(shape, INK, 1.5, true)
	draw_rect(Rect2(at + Vector2(-1.5, 1), Vector2(3, 5)), INK)


## Outpost spots you have scouted (red once yours) and the carts on the road.
func _draw_caravans(cell_size: Vector2) -> void:
	if caravans == null:
		return
	var spots := caravans.sites()
	for cell in spots:
		if not _state.world.is_scouted(cell) and caravans.outpost_at(cell).is_empty():
			continue
		var at := pan + (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size * zoom
		var ink := INK if caravans.outpost_at(cell).is_empty() else RED_INK
		draw_colored_polygon(PackedVector2Array([at + Vector2(-8, 6), at + Vector2(0, -8), at + Vector2(8, 6)]), ink)
		_draw_text(at + Vector2(0, 24), spots[cell].display_name, 16, ink, 6)
	for cart in caravans.theirs:
		var spot := pan + caravans.their_spot(cart) * cell_size * zoom
		draw_rect(Rect2(spot + Vector2(-8, -7), Vector2(16, 9)), INK)
		for side: float in [-5.0, 5.0]:
			draw_circle(spot + Vector2(side, 5), 3.5, INK, true, -1.0, true)
		_draw_text(spot + Vector2(0, -12), "%s's caravan" % _state.region.place(cart["from"]).name, 14, INK, 6)
	var home := (Vector2(_state.region.home) + Vector2(0.5, 0.5)) * cell_size
	for trip in caravans.trips:
		var far: Vector2 = (Vector2(trip["cell"]) + Vector2(0.5, 0.5)) * cell_size
		var done := clampf(inverse_lerp(trip["start"], trip["arrive"], _state.clock.total_hours), 0.0, 1.0)
		var at := pan + far.lerp(home, done) * zoom
		draw_rect(Rect2(at + Vector2(-8, -7), Vector2(16, 9)), RED_INK)
		for side: float in [-5.0, 5.0]:
			draw_circle(at + Vector2(side, 5), 3.5, INK, true, -1.0, true)


## Broken walls.
func _draw_ruin(at: Vector2) -> void:
	draw_polyline(PackedVector2Array([at + Vector2(-9, 6), at + Vector2(-9, -6), at + Vector2(-5, -3),
			at + Vector2(-3, 6)]), INK, 1.5, true)
	draw_polyline(PackedVector2Array([at + Vector2(3, 6), at + Vector2(4, -1), at + Vector2(8, -4),
			at + Vector2(9, 6)]), INK, 1.5, true)
	draw_line(at + Vector2(-13, 6), at + Vector2(13, 6), INK, 1.5, true)


## `text` centred on `at`, with a paper-coloured edge if `outline` is above 0.
func _draw_text(at: Vector2, text: String, font_size: int, color: Color, outline: int) -> void:
	var font := get_theme_default_font()
	var spot := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0, 0)
	if outline > 0:
		draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, outline, PAPER)
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _gui_input(event: InputEvent) -> void:
	if zoom <= 0.0:
		return
	if event.is_action_pressed(&"camera_zoom_in"):
		zoom_by(ZOOM_STEP, (event as InputEventMouseButton).position)
		accept_event()
	elif event.is_action_pressed(&"camera_zoom_out"):
		zoom_by(1.0 / ZOOM_STEP, (event as InputEventMouseButton).position)
		accept_event()
	elif event.is_action_pressed(&"select_building"):
		_pressed = true
		_dragged = 0.0
		accept_event()
	elif event.is_action_released(&"select_building"):
		if _pressed and _dragged <= CLICK_SLACK:
			var cell := cell_at((event as InputEventMouseButton).position)
			if covers(cell):
				cell_clicked.emit(cell)
		_pressed = false
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		_dragged += (event as InputEventMouseMotion).relative.length()
		pan += (event as InputEventMouseMotion).relative
		queue_redraw()
		accept_event()
