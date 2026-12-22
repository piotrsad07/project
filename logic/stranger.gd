class_name Stranger
extends RefCounted
## Someone waiting at a house door to be let in. `person` is a full settler (name, age, traits,
## passions) who has not joined: not in WorkerSystem.workers and without a settler number.
## `person.home` is the house they wait at. GameState.stranger holds the one who waits.

var person: Worker
## Game days left before they give up and move on.
var days_left: int


func _init(who: Worker, days: int) -> void:
	person = who
	days_left = days
