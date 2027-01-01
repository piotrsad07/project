class_name Saga
extends RefCounted
## What raids have left behind, as plain data (RaidStory changes it; it is saved).

signal changed

## Vector4i(x, y, day made, 1 = grave cross, 0 = scorched ground).
var marks: Array[Vector4i] = []
var trophies: Array[String] = []
## The song of a beaten raid cheers the village before this day.
var song_until: int = 0
## How many times bandits have been paid to go away.
var parleys: int = 0
## Settler id -> the foe they swore revenge on.
var oaths: Dictionary[int, String] = {}
## The settler the raiders carried off (null = nobody), and the day they come home unpaid.
var captive: Worker
var captive_until: int = 0


## Without the captive: the save adds it (it needs the settler serializer).
func to_dictionary() -> Dictionary:
	var sworn := {}
	for id in oaths:
		sworn[str(id)] = oaths[id]
	return {"marks": marks.map(func(m: Vector4i) -> Array: return [m.x, m.y, m.z, m.w]),
			"trophies": trophies.duplicate(), "song_until": song_until, "parleys": parleys,
			"oaths": sworn, "captive_until": captive_until}


func read(data: Dictionary) -> void:
	marks.clear()
	for m: Array in data.get("marks", []):
		marks.append(Vector4i(int(m[0]), int(m[1]), int(m[2]), int(m[3])))
	trophies.assign(data.get("trophies", []))
	song_until = int(data.get("song_until", 0))
	parleys = int(data.get("parleys", 0))
	oaths.clear()
	var sworn: Dictionary = data.get("oaths", {})
	for id: String in sworn:
		oaths[int(id)] = str(sworn[id])
	captive_until = int(data.get("captive_until", 0))
	changed.emit()
