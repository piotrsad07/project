class_name WorldMapView
extends Control
## The drawn land of the world map: one pixel a tile, made by the map generator, with the
## owned cells, the neighbour villages and the paths to them. The wheel zooms, dragging moves,
## and a click picks a world cell.

signal cell_clicked(cell: Vector2i)

const GROUND := {
	MapData.Tile.GRASS: Color(0.47, 0.53, 0.3), MapData.Tile.TREE: Color(0.24, 0.36, 0.2),
	MapData.Tile.STONE: Color(0.56, 0.54, 0.47), MapData.Tile.MOUNTAIN: Color(0.38, 0.33, 0.29),
	MapData.Tile.WATER: Color(0.24, 0.39, 0.58), MapData.Tile.FORD: Color(0.5, 0.66, 0.68),
}
const OWNED_COLOR := Color(0.93, 0.75, 0.3)
const INK := Color(0.12, 0.08, 0.05)
const VILLAGE_WALL := Color(0.86, 0.78, 0.6)
const VILLAGE_ROOF := Color(0.6, 0.26, 0.18)
const HAMLET_ROOF := Color(0.35, 0.3, 0.55)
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
var _state: GameState
var _textures: Dictionary[Vector2i, ImageTexture] = {}
var _pressed: bool = false
var _dragged: float = 0.0


func setup(state: GameState) -> void:
	_state = state
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_textures.clear()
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
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var cell_size := Vector2(_cell_size())
	draw_set_transform(pan, 0.0, Vector2(zoom, zoom))
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var cell := Vector2i(x, y)
			draw_texture(_texture(cell), Vector2(cell) * cell_size)
	_draw_paths(cell_size)
	for cell in _state.world.owned_cells():
		draw_rect(Rect2(Vector2(cell) * cell_size, cell_size), OWNED_COLOR, false, 3.0 / zoom)
	if selected != null:
		draw_rect(Rect2(Vector2(selected) * cell_size, cell_size), Color.WHITE, false, 2.0 / zoom)
	draw_set_transform(Vector2.ZERO)
	_draw_places(cell_size)


func _texture(cell: Vector2i) -> ImageTexture:
	if not _textures.has(cell):
		var settings := _state.map_settings.duplicate() as MapSettings
		settings.world_cell = cell
		var land := MapGenerator.preview(settings)
		var image := Image.create_empty(land.width, land.height, false, Image.FORMAT_RGB8)
		for y in land.height:
			for x in land.width:
				var color: Color = GROUND[land.get_tile(x, y)]
				# A little unevenness, so open land isn't one flat colour.
				image.set_pixel(x, y, color.darkened(float(hash(Vector2i(x, y) + cell * 977) % 7) / 100.0))
		_textures[cell] = ImageTexture.create_from_image(image)
	return _textures[cell]


func _draw_paths(cell_size: Vector2) -> void:
	for place in _state.region.living():
		if not place.hamlet:
			draw_polyline(RegionPaths.points(place, cell_size), RegionPaths.TRACK.color, 1.6)


## Little houses and names, the same size at every zoom.
func _draw_places(cell_size: Vector2) -> void:
	_draw_village(pan + (Vector2(_state.region.home) + Vector2(0.5, 0.5)) * cell_size * zoom, "Your village", OWNED_COLOR)
	for place in _state.region.places:
		var at := pan + (Vector2(place.cell) * cell_size + Vector2(place.spot)) * zoom
		if not place.alive():
			_draw_label(at, "%s (ruins)" % place.name)
			draw_rect(Rect2(at - Vector2(7, 4), Vector2(14, 8)), GROUND[MapData.Tile.STONE])
		else:
			_draw_village(at, place.name, HAMLET_ROOF if place.hamlet else VILLAGE_ROOF)


func _draw_village(at: Vector2, title: String, roof: Color) -> void:
	for offset: Vector2 in [Vector2(-11, 3), Vector2(9, 5), Vector2(0, -6)]:
		var corner := at + offset
		draw_rect(Rect2(corner + Vector2(-6, -3), Vector2(12, 9)), VILLAGE_WALL)
		draw_colored_polygon(PackedVector2Array([corner + Vector2(-8, -2), corner + Vector2(0, -11),
				corner + Vector2(8, -2)]), roof)
	_draw_label(at, title)


func _draw_label(at: Vector2, title: String) -> void:
	var font := get_theme_default_font()
	var spot := at + Vector2(-font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2.0, 28)
	draw_string_outline(font, spot, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, INK)
	draw_string(font, spot, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)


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
