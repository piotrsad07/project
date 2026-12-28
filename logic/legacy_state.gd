class_name LegacyState
extends RefCounted
## What the village's history remembers, saved as "legacy". Plain data.

## Events that already gave a spot its name.
var named: Array[String] = []
## Goods made since the start, resource id -> amount (only those some renown counts).
var made: Dictionary[String, int] = {}
## RenownDef.id ("" = not known for anything yet).
var known_for: String = ""
var contest_year: int = 0
var writer_id: int = 0
## One picture a day, oldest first: {"day": int, "year": int, "png": base64 text}.
var frames: Array[Dictionary] = []


func to_dictionary() -> Dictionary:
	return {"named": named, "made": made, "known_for": known_for, "contest_year": contest_year,
			"writer": writer_id, "frames": frames}


func read(data: Dictionary) -> void:
	named.assign(data.get("named", []))
	for id in data.get("made", {}):
		made[str(id)] = int(data["made"][id])
	known_for = str(data.get("known_for", ""))
	contest_year = int(data.get("contest_year", 0))
	writer_id = int(data.get("writer", 0))
	for frame in data.get("frames", []):
		frames.append({"day": int(frame.get("day", 1)), "year": int(frame.get("year", 1)), "png": str(frame.get("png", ""))})
