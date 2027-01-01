class_name Raid
extends RefCounted
## One raid on the village: who is coming, from where and how far along it is.

enum Stage { SIGHTED, ATTACKING }

var stage: Stage = Stage.SIGHTED
var origin: String = ""
## "" = nobody in particular.
var leader: String = ""
## The neighbour village that sent them (0 = bandits).
var place: int = 0
var kinds: Array[EnemyDef] = []
## Game hours until they reach the map (while sighted).
var hours_left: int = 0
## Where they take goods from (while attacking).
var loot_tile := Worker.NO_POST
## The door of the pen some of them are after.
var stock_tile := Worker.NO_POST


## Who they are, by the leader's name if they have one.
func foe() -> String:
	return leader if leader != "" else origin


func to_dictionary() -> Dictionary:
	return {"stage": int(stage), "origin": origin, "leader": leader, "place": place, "hours": hours_left,
			"x": loot_tile.x, "y": loot_tile.y, "sx": stock_tile.x, "sy": stock_tile.y,
			"kinds": kinds.map(func(kind: EnemyDef) -> String: return String(kind.id))}


## Null if nothing usable is in it.
static func from_dictionary(data: Dictionary) -> Raid:
	var raid := Raid.new()
	for id in data.get("kinds", []):
		var kind := EnemyDef.find(StringName(str(id)))
		if kind != null:
			raid.kinds.append(kind)
	if raid.kinds.is_empty():
		return null
	raid.stage = clampi(int(data.get("stage", 0)), 0, Stage.ATTACKING) as Stage
	raid.origin = str(data.get("origin", ""))
	raid.leader = str(data.get("leader", ""))
	raid.place = int(data.get("place", 0))
	raid.hours_left = maxi(int(data.get("hours", 0)), 0)
	raid.loot_tile = Vector2i(int(data.get("x", Worker.NO_POST.x)), int(data.get("y", Worker.NO_POST.y)))
	raid.stock_tile = Vector2i(int(data.get("sx", Worker.NO_POST.x)), int(data.get("sy", Worker.NO_POST.y)))
	return raid
