class_name HappinessReason
extends RefCounted
## One thing that raises or lowers a settler's happiness, e.g. "Homeless" -20.

var text: String
var points: int


func _init(reason_text: String, reason_points: int) -> void:
	text = reason_text
	points = reason_points


## "Homeless −20" or "Has a home +10".
func line() -> String:
	return "%s %s%d" % [text, "+" if points > 0 else "−", absi(points)]
