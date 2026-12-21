class_name ChronicleEntry
extends RefCounted
## One line of the village chronicle: what happened, on which day, and to whom.

## The game day it happened on (1 = the first day).
var day: int = 1
## What sort of event, e.g. &"birth" or &"feast".
var kind: StringName = &""
## The finished sentence shown to the player.
var text: String = ""
## settler_id of everyone involved (their life stories show this entry).
var people: Array[int] = []


func _init(entry_day: int = 1, entry_kind: StringName = &"", entry_text: String = "") -> void:
	day = entry_day
	kind = entry_kind
	text = entry_text


func is_about(settler_id: int) -> bool:
	return people.has(settler_id)
