class_name CameraSpots
extends RefCounted
## The views the player has remembered in this village. Kept with the save; no game rule
## reads them.

const COUNT := 4

var _spots: Dictionary[int, Dictionary] = {}


## Remembers a view in slot 1 to COUNT: the point looked at, quarter turns and distance.
func store(slot: int, point: Vector2, turns: int, distance: float) -> void:
	if slot >= 1 and slot <= COUNT:
		_spots[slot] = {"x": point.x, "z": point.y, "turns": turns, "distance": distance}


func has(slot: int) -> bool:
	return _spots.has(slot)


func point(slot: int) -> Vector2:
	return Vector2(float(_spots[slot]["x"]), float(_spots[slot]["z"]))


func turns(slot: int) -> int:
	return int(_spots[slot]["turns"])


func distance(slot: int) -> float:
	return float(_spots[slot]["distance"])


## Plain data for the save file.
func to_dictionary() -> Dictionary:
	var result := {}
	for slot in _spots:
		result[str(slot)] = _spots[slot].duplicate()
	return result


## Older saves have none; anything that is not a whole spot is left out.
func read(data: Variant) -> void:
	_spots.clear()
	if not (data is Dictionary):
		return
	for key in data:
		var spot: Variant = data[key]
		if spot is Dictionary and spot.has_all(["x", "z", "turns", "distance"]):
			store(int(str(key)), Vector2(float(spot["x"]), float(spot["z"])),
					int(spot["turns"]), float(spot["distance"]))
