class_name TiesState
extends RefCounted
## What family ties need remembered between days: weddings still to be held and heirlooms
## waiting for someone to grow up. GameState owns one (`GameState.ties`). No nodes.

## (wife's settler_id, husband's settler_id), oldest first.
var weddings: Array[Vector2i] = []
## The game day of the last wedding held (0 = never).
var last_wedding_day: int = 0
## Heirlooms of the dead: {"owner": settler_id, "item": Dictionary (see Worker.heirloom)}.
var held: Array[Dictionary] = []


func to_dictionary() -> Dictionary:
	return {
		"weddings": weddings.map(func(pair: Vector2i) -> Array: return [pair.x, pair.y]),
		"last_wedding_day": last_wedding_day,
		"held": held.duplicate(true),
	}


## Replaces everything: couples paired again while loading must not get a second wedding.
func read(data: Dictionary) -> void:
	weddings.clear()
	for pair: Array in data.get("weddings", []):
		weddings.append(Vector2i(int(pair[0]), int(pair[1])))
	last_wedding_day = int(data.get("last_wedding_day", 0))
	held.clear()
	for entry: Dictionary in data.get("held", []):
		held.append({"owner": int(entry.get("owner", 0)), "item": read_item(entry.get("item", {}))})


## A heirloom from a save: {"name", "skill", "family"} or empty.
static func read_item(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {}
	return {"name": str(data.get("name", "")), "skill": str(data.get("skill", "")),
			"family": str(data.get("family", ""))}
