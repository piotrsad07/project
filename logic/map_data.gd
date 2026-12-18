class_name MapData
extends RefCounted
## A grid that records what is on each tile. Pure data: nothing is drawn here.

## WATER is new: the map generator doesn't make lakes yet, so for now it only appears in tests.
## STUMP is what a chopped TREE leaves behind (walkable). SAPLING is a young tree a forester
## planted (walkable); it grows into a TREE. New kinds go at the end.
enum Tile { GRASS, TREE, STONE, WATER, STUMP, SAPLING }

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


## How many tiles of the given kind the map has.
func count(tile: Tile) -> int:
	return _tiles.count(tile)


## True if both maps have exactly the same size and tiles.
func equals(other: MapData) -> bool:
	return width == other.width and height == other.height and _tiles == other._tiles


func _index(x: int, y: int) -> int:
	return y * width + x
