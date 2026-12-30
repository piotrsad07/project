class_name Timelapse
extends RefCounted
## A small map picture of the village each day (one pixel a tile), for the yearly timelapse.
## Drawn from the game's data, so it needs no screen. No nodes.

const GROUND := {
	MapData.Tile.GRASS: Color(0.33, 0.6, 0.27), MapData.Tile.TREE: Color(0.16, 0.4, 0.17),
	MapData.Tile.STONE: Color(0.55, 0.55, 0.55), MapData.Tile.WATER: Color(0.22, 0.45, 0.7),
	MapData.Tile.STUMP: Color(0.5, 0.36, 0.22), MapData.Tile.SAPLING: Color(0.3, 0.62, 0.25),
	MapData.Tile.BERRY_BUSH: Color(0.22, 0.5, 0.2), MapData.Tile.BERRY_BUSH_EMPTY: Color(0.22, 0.5, 0.2),
	MapData.Tile.FIELD: Color(0.75, 0.65, 0.3), MapData.Tile.VOID: Color(0.1, 0.1, 0.1),
	MapData.Tile.CLAY: Color(0.72, 0.45, 0.3), MapData.Tile.SAND: Color(0.88, 0.8, 0.5),
	MapData.Tile.MOUNTAIN: Color(0.42, 0.38, 0.36), MapData.Tile.RUIN: Color(0.68, 0.66, 0.58),
	MapData.Tile.FORD: Color(0.45, 0.65, 0.75),
}


## Adds today's picture and drops the oldest past `kept`.
static func record(state: GameState, kept: int) -> void:
	state.legacy.frames.append({"day": state.clock.day(), "year": state.clock.year(),
			"png": Marshalls.raw_to_base64(picture(state).save_png_to_buffer())})
	while state.legacy.frames.size() > kept:
		state.legacy.frames.pop_front()


static func picture(state: GameState) -> Image:
	var area: Rect2i = state.map.rect()
	var image := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGB8)
	for y in area.size.y:
		for x in area.size.x:
			image.set_pixel(x, y, GROUND[state.map.get_tile(area.position.x + x, area.position.y + y)])
	for cell in state.road_cells():
		image.set_pixelv(cell - area.position, state.road_at(cell).color)
	for building in state.buildings:
		if not building.is_under_construction():
			for cell in building.cells():
				image.set_pixelv(cell - area.position, building.type.color)
	return image


## The picture stored in a frame, or null if the text is damaged.
static func decode(png: String) -> Image:
	var image := Image.new()
	var bytes := Marshalls.base64_to_raw(png)
	return image if not bytes.is_empty() and image.load_png_from_buffer(bytes) == OK else null
