class_name QuarrelState
extends RefCounted
## The quarrel waiting for the player's judgement, and when the next may come. GameState owns
## one (`GameState.quarrel`).

## The two who wait (0 = nobody).
var first_id: int = 0
var second_id: int = 0
var days_left: int = 0
## No new quarrel before this day.
var next_day: int = 0
## "a:b" -> the day from which these two may quarrel before you again.
var pair_days: Dictionary = {}


func clear() -> void:
	first_id = 0
	second_id = 0
	days_left = 0


func to_dictionary() -> Dictionary:
	return {"a": first_id, "b": second_id, "days": days_left, "next_day": next_day,
			"pairs": pair_days.duplicate()}


func read(data: Dictionary) -> void:
	first_id = int(data.get("a", 0))
	second_id = int(data.get("b", 0))
	days_left = int(data.get("days", 0))
	next_day = int(data.get("next_day", 0))
	pair_days.clear()
	var pairs: Dictionary = data.get("pairs", {})
	for key in pairs:
		pair_days[str(key)] = int(pairs[key])
