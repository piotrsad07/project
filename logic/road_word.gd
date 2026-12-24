class_name RoadWord
extends RefCounted
## What travellers say about how the village treats strangers. GameState owns one
## (`GameState.road_word`). Numbers: RoadWordDef. No nodes.

var def: RoadWordDef = preload("res://data/road_word.tres")
var score: int = 0
## Days since the score last moved.
var quiet_days: int = 0


func welcomed() -> void:
	_move(def.welcome_points)


## Someone was turned away, or gave up waiting.
func refused() -> void:
	_move(-def.refusal_points)


func on_new_day() -> void:
	if score == 0:
		quiet_days = 0
		return
	quiet_days += 1
	if quiet_days >= def.fade_days:
		score -= signi(score)
		quiet_days = 0


## The daily chance of a stranger, from the usual one.
func arrival_chance(usual: float) -> float:
	return usual * (1.0 + def.chance_per_point * score)


## +1 = the next stranger brings one passion more, -1 = one fewer, 0 = as usual. Rolls only
## when the score is far enough from zero.
func passion_shift(rng: RandomNumberGenerator) -> int:
	if score >= def.good_from and rng.randf() < def.passion_chance:
		return 1
	if score <= def.bad_from and rng.randf() < def.passion_chance:
		return -1
	return 0


## One line for the player.
func describe() -> String:
	if score > 0:
		return "Word on the road: welcoming. Strangers come a little more often."
	if score < 0:
		return "Word on the road: cold. Strangers come a little less often."
	return "Word on the road: fair."


func to_dictionary() -> Dictionary:
	return {"score": score, "quiet_days": quiet_days}


## Saves from before have nothing: a fair name.
func read(data: Dictionary) -> void:
	score = clampi(int(data.get("score", 0)), -def.limit, def.limit)
	quiet_days = maxi(int(data.get("quiet_days", 0)), 0)


func _move(points: int) -> void:
	if points == 0:
		return
	score = clampi(score + points, -def.limit, def.limit)
	quiet_days = 0
