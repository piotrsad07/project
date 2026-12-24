class_name SpeakerState
extends RefCounted
## Who speaks for the village and what that does. GameState owns one (`GameState.speaker`).

## The speaker's settler_id (0 = none).
var settler_id: int = 0
## The year of the last choice. A new one is made once the year is later than this.
var year: int = 1
var work_speed: float = 0.0
var move_speed: float = 0.0
var hunger_drain: float = 0.0
var happiness: int = 0


## "+3% work speed, +3 happiness", or "a quiet year".
func effects_text() -> String:
	var parts: PackedStringArray = []
	var shares := {"work speed": work_speed, "walking speed": move_speed, "hunger": hunger_drain}
	for what: String in shares:
		if not is_zero_approx(shares[what]):
			parts.append("%+d%% %s" % [roundi(shares[what] * 100.0), what])
	if happiness != 0:
		parts.append("%+d happiness" % happiness)
	return ", ".join(parts) if not parts.is_empty() else "a quiet year"


func to_dictionary() -> Dictionary:
	return {"id": settler_id, "year": year, "work_speed": work_speed, "move_speed": move_speed,
			"hunger_drain": hunger_drain, "happiness": happiness}


## Saves from before have no speaker until the year after `current_year`.
func read(data: Dictionary, current_year: int) -> void:
	settler_id = int(data.get("id", 0))
	year = int(data.get("year", current_year))
	work_speed = float(data.get("work_speed", 0.0))
	move_speed = float(data.get("move_speed", 0.0))
	hunger_drain = float(data.get("hunger_drain", 0.0))
	happiness = int(data.get("happiness", 0))
