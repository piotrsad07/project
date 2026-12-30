class_name MapData
extends RefCounted
## A grid that records what is on each tile. Pure data: nothing is drawn here.

## WATER is a lake tile (solid); the generator makes lakes when MapSettings.lake_count > 0.
## STUMP is what a chopped TREE leaves behind (walkable). SAPLING is a young tree a forester
## planted (walkable); it grows into a TREE. BERRY_BUSH and BERRY_BUSH_EMPTY are solid bushes
## foragers pick (full, then empty until it regrows). FIELD is a farm field tile (walkable,
## a little slower; its crop lives in FieldService). VOID is ground outside the owned world cells
## (solid, nothing can be built there). MOUNTAIN is a solid ridge; RUIN can be searched once.
## FORD is a shallow river crossing (walkable, slow). New kinds go at the end.
enum Tile { GRASS, TREE, STONE, WATER, STUMP, SAPLING, BERRY_BUSH, BERRY_BUSH_EMPTY, FIELD, VOID, CLAY, SAND, MOUNTAIN, RUIN, FORD }

## The map is a rectangle of tiles. `origin` is the tile coordinate of its top-left corner: 0, 0
## for a plain map, and it moves to negative numbers when the map grows west or north (see
## grow_to_include), so nothing already on the map ever changes its coordinates.
var origin: Vector2i = Vector2i.ZERO
var width: int
var height: int
var _tiles: PackedByteArray


func _init(map_width: int, map_height: int) -> void:
	width = map_width
	height = map_height
	_tiles = PackedByteArray()
	_tiles.resize(width * height)
	_tiles.fill(Tile.GRASS)


func get_tile(x: int, y: int) -> Tile:
	return _tiles[_index(x, y)] as Tile


func set_tile(x: int, y: int, tile: Tile) -> void:
	_tiles[_index(x, y)] = tile


## True if the cell is on the map.
func in_bounds(x: int, y: int) -> bool:
	return x >= origin.x and y >= origin.y and x < origin.x + width and y < origin.y + height


## The tiles the map covers, as a rectangle (use it to loop over every tile).
func rect() -> Rect2i:
	return Rect2i(origin, Vector2i(width, height))


## Makes the map big enough to hold `area` too. Old tiles keep their coordinates; the new
## ground is VOID until something is pasted over it.
func grow_to_include(area: Rect2i) -> void:
	var bigger := rect().merge(area)
	if bigger == rect():
		return
	var old_tiles := _tiles
	var old_rect := rect()
	origin = bigger.position
	width = bigger.size.x
	height = bigger.size.y
	_tiles = PackedByteArray()
	_tiles.resize(width * height)
	_tiles.fill(Tile.VOID)
	for y in range(old_rect.position.y, old_rect.end.y):
		for x in range(old_rect.position.x, old_rect.end.x):
			_tiles[_index(x, y)] = old_tiles[(y - old_rect.position.y) * old_rect.size.x + (x - old_rect.position.x)]


## Copies every tile of `other` onto this map, with its top-left tile at `at` (it must fit).
func paste(other: MapData, at: Vector2i) -> void:
	for y in other.height:
		for x in other.width:
			set_tile(at.x + x, at.y + y, other.get_tile(other.origin.x + x, other.origin.y + y))


## How many tiles of the given kind the map has.
func count(tile: Tile) -> int:
	return _tiles.count(tile)


## True if both maps have exactly the same size and tiles.
func equals(other: MapData) -> bool:
	return rect() == other.rect() and _tiles == other._tiles


func _index(x: int, y: int) -> int:
	return (y - origin.y) * width + (x - origin.x)
