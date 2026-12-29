class_name VisitorState
extends RefCounted
## What visitors left behind, saved with the game: map pieces, the cache they lead to, the old
## road and the painted doors. No nodes.

## A door was painted, a piece offered or bought, or the old road opened.
@warning_ignore("unused_signal")
signal changed

const NO_CACHE := Vector2i(-1000000, -1000000)

var pieces: int = 0
## The market day the merchant has a piece for sale (0 = never).
var offer_day: int = 0
## Where the completed map points (NO_CACHE = nowhere yet).
var cache: Vector2i = NO_CACHE
var road_open: bool = false
## The day the travelling players last came (0 = never).
var players_day: int = 0
## Top-left tiles of the houses whose door is painted.
var painted: Array[Vector2i] = []


func to_dictionary() -> Dictionary:
	return {
		"pieces": pieces, "offer_day": offer_day, "cache": [cache.x, cache.y], "road_open": road_open,
		"players_day": players_day,
		"painted": painted.map(func(cell: Vector2i) -> Array: return [cell.x, cell.y]),
	}


func read(data: Dictionary) -> void:
	pieces = int(data.get("pieces", 0))
	offer_day = int(data.get("offer_day", 0))
	var spot: Array = data.get("cache", [])
	cache = Vector2i(int(spot[0]), int(spot[1])) if spot.size() == 2 else NO_CACHE
	road_open = bool(data.get("road_open", false))
	players_day = int(data.get("players_day", 0))
	painted.clear()
	for entry: Array in data.get("painted", []):
		painted.append(Vector2i(int(entry[0]), int(entry[1])))
