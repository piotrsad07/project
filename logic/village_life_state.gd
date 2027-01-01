class_name VillageLifeState
extends RefCounted
## What village life remembers between days. Plain data, saved as is.

var animals: Array[Vector2i] = []
var cats: int = 0
var dogs: int = 0
## Open wishes: {"id": settler_id, "who": name, "resource": id, "amount": int}.
## "id" says whose wish it is (two settlers can share a name); "who" is the name shown.
var wishes: Array[Dictionary] = []
## Ids of the charter rules switched on.
var charter: Array[StringName] = []
## Named places: tile -> name.
var places: Dictionary[Vector2i, String] = {}
## Lines of remembrance and of masterworks, oldest first.
var memorials: Array[String] = []
var masterworks: Array[String] = []
## True once the Great Banner Hall has stood (the rank goal is done).
var won: bool = false
## The year the autumn hunt was last called (0 = never).
var last_hunt_year: int = 0
## The last day the daily rules ran (0 = never).
var last_day: int = 0
## settler_id of the one the dog follows (0 = nobody).
var dog_friend: int = 0
## settler_id -> the day of their last bath.
var bathed: Dictionary[int, int] = {}
## settler_id -> {"kind": "fire", "until": day it has healed}.
var fears: Dictionary[int, Dictionary] = {}
## settler_id of the one saved -> settler_id of the one they owe their life.
var debts: Dictionary[int, int] = {}


func frighten(settler_id: int, kind: String, until_day: int) -> void:
	fears[settler_id] = {"kind": kind, "until": until_day}


func fear_of(settler_id: int) -> String:
	return fears.get(settler_id, {}).get("kind", "")


func bathed_since(settler_id: int, day: int) -> bool:
	return bathed.has(settler_id) and bathed[settler_id] > day


## A settler's name changed: their open wishes show the new one.
func rename_wisher(settler_id: int, new_name: String) -> void:
	for wish in wishes:
		if wish["id"] == settler_id:
			wish["who"] = new_name


func has_wish(settler_id: int) -> bool:
	return wishes.any(func(wish: Dictionary) -> bool: return wish["id"] == settler_id)


func drop_wishes_of(settler_id: int) -> void:
	wishes = wishes.filter(func(wish: Dictionary) -> bool: return wish["id"] != settler_id)


## Older saves only wrote the name: gives each such wish the first settler called that.
func find_wisher_ids(workers: Array[Worker]) -> void:
	for wish in wishes:
		if wish["id"] != 0:
			continue
		for worker in workers:
			if worker.display_name == wish["who"]:
				wish["id"] = worker.settler_id
				break


func to_dictionary() -> Dictionary:
	var named: Array = []
	for cell in places:
		named.append([cell.x, cell.y, places[cell]])
	return {
		"animals": animals.map(func(cell: Vector2i) -> Array: return [cell.x, cell.y]),
		"cats": cats, "dogs": dogs, "wishes": wishes,
		"charter": charter.map(func(id: StringName) -> String: return String(id)),
		"places": named, "memorials": memorials, "masterworks": masterworks,
		"won": won, "last_day": last_day, "last_hunt_year": last_hunt_year,
		"dog_friend": dog_friend,
		"bathed": bathed.keys().map(func(id: int) -> Array: return [id, bathed[id]]),
		"fears": fears.keys().map(func(id: int) -> Array: return [id, fears[id]["kind"], fears[id]["until"]]),
		"debts": debts.keys().map(func(id: int) -> Array: return [id, debts[id]]),
	}


func read(data: Dictionary) -> void:
	for cell in data.get("animals", []):
		animals.append(Vector2i(int(cell[0]), int(cell[1])))
	cats = int(data.get("cats", 0))
	dogs = int(data.get("dogs", 0))
	for wish in data.get("wishes", []):
		wishes.append({"id": int(wish.get("id", 0)), "who": str(wish["who"]), "resource": str(wish["resource"]), "amount": int(wish["amount"])})
	for id in data.get("charter", []):
		charter.append(StringName(id))
	for entry in data.get("places", []):
		places[Vector2i(int(entry[0]), int(entry[1]))] = str(entry[2])
	memorials.assign(data.get("memorials", []))
	masterworks.assign(data.get("masterworks", []))
	won = bool(data.get("won", false))
	last_day = int(data.get("last_day", 0))
	last_hunt_year = int(data.get("last_hunt_year", 0))
	dog_friend = int(data.get("dog_friend", 0))
	for entry in data.get("bathed", []):
		bathed[int(entry[0])] = int(entry[1])
	for entry in data.get("fears", []):
		frighten(int(entry[0]), str(entry[1]), int(entry[2]))
	for entry in data.get("debts", []):
		debts[int(entry[0])] = int(entry[1])
