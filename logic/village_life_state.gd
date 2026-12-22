class_name VillageLifeState
extends RefCounted
## What village life remembers between days. Plain data, saved as is.

var animals: Array[Vector2i] = []
var cats: int = 0
var dogs: int = 0
## Open wishes: {"who": name, "resource": id, "amount": int}.
var wishes: Array[Dictionary] = []
## Ids of the charter rules switched on.
var charter: Array[StringName] = []
## Named places: tile -> name.
var places: Dictionary[Vector2i, String] = {}
## Lines of remembrance and of masterworks, oldest first.
var memorials: Array[String] = []
var masterworks: Array[String] = []
var won: bool = false
## The last day the daily rules ran (0 = never).
var last_day: int = 0


## A settler's name changed: their open wishes follow.
func rename_wisher(old_name: String, new_name: String) -> void:
	for wish in wishes:
		if wish["who"] == old_name:
			wish["who"] = new_name


func to_dictionary() -> Dictionary:
	var named: Array = []
	for cell in places:
		named.append([cell.x, cell.y, places[cell]])
	return {
		"animals": animals.map(func(cell: Vector2i) -> Array: return [cell.x, cell.y]),
		"cats": cats, "dogs": dogs, "wishes": wishes,
		"charter": charter.map(func(id: StringName) -> String: return String(id)),
		"places": named, "memorials": memorials, "masterworks": masterworks,
		"won": won, "last_day": last_day,
	}


func read(data: Dictionary) -> void:
	for cell in data.get("animals", []):
		animals.append(Vector2i(int(cell[0]), int(cell[1])))
	cats = int(data.get("cats", 0))
	dogs = int(data.get("dogs", 0))
	for wish in data.get("wishes", []):
		wishes.append({"who": str(wish["who"]), "resource": str(wish["resource"]), "amount": int(wish["amount"])})
	for id in data.get("charter", []):
		charter.append(StringName(id))
	for entry in data.get("places", []):
		places[Vector2i(int(entry[0]), int(entry[1]))] = str(entry[2])
	memorials.assign(data.get("memorials", []))
	masterworks.assign(data.get("masterworks", []))
	won = bool(data.get("won", false))
	last_day = int(data.get("last_day", 0))
