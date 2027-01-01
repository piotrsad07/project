class_name BanditState
extends RefCounted
## The rival bandit leader's memory, their camp and the village's prisoners, saved with the
## game. No nodes.

## The camp appeared or fell, or the prisoners changed.
@warning_ignore("unused_signal")
signal changed

const NO_CAMP := Vector2i(-1000000, -1000000)

var leader: String = ""
## What the leader remembers.
var beaten: int = 0
var burned: int = 0
var released: int = 0
var jailed: int = 0
var camp := NO_CAMP
## Whether the village knows where the camp is.
var found: bool = false
## Footprints towards the camp show until this day.
var trail_until: int = 0
## Enemy kind ids still alive at the camp.
var garrison: Array[String] = []
## What raids carried off to the camp: resource id (or "silver") -> amount.
var chest: Dictionary[String, int] = {}
## The camp is under attack right now.
var fighting: bool = false
var next_camp_day: int = 0
## {"name": String, "kind": String, "willing": float}
var prisoners: Array[Dictionary] = []


func has_camp() -> bool:
	return camp != NO_CAMP


func to_dictionary() -> Dictionary:
	var goods: Array = []
	for id in chest:
		goods.append([id, chest[id]])
	return {"leader": leader, "beaten": beaten, "burned": burned, "released": released, "jailed": jailed,
			"camp": [camp.x, camp.y], "garrison": garrison.duplicate(), "chest": goods, "fighting": fighting,
			"next_day": next_camp_day, "found": found, "trail": trail_until, "prisoners": prisoners.duplicate(true)}


func read(data: Dictionary) -> void:
	leader = str(data.get("leader", ""))
	beaten = int(data.get("beaten", 0))
	burned = int(data.get("burned", 0))
	released = int(data.get("released", 0))
	jailed = int(data.get("jailed", 0))
	var spot: Array = data.get("camp", [])
	camp = Vector2i(int(spot[0]), int(spot[1])) if spot.size() == 2 else NO_CAMP
	garrison.assign(data.get("garrison", []).map(func(id: Variant) -> String: return str(id)))
	chest.clear()
	for entry: Array in data.get("chest", []):
		chest[str(entry[0])] = int(entry[1])
	fighting = bool(data.get("fighting", false))
	found = bool(data.get("found", true))   # older saves drew the camp
	trail_until = int(data.get("trail", 0))
	next_camp_day = int(data.get("next_day", 0))
	prisoners.clear()
	for entry: Dictionary in data.get("prisoners", []):
		prisoners.append({"name": str(entry.get("name", "")), "kind": str(entry.get("kind", "")),
				"willing": float(entry.get("willing", 0.0))})
