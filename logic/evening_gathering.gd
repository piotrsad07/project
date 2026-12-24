class_name EveningGathering
extends RefCounted
## Something settlers come together for in the evening, such as a tale by the fire or a wedding.
## Start one with DailyRoutine.call_gathering(). It ends when the evening does.

## The guests stand by this building's door.
var place: PlacedBuilding
## Status lines while walking there and while there.
var going_label: String = "Going to a gathering"
var label: String = "At a gathering"
## settler_id of those invited (empty = everyone).
var guest_ids: Array[int] = []
## One guest who has a status line of their own, such as the storyteller (0 = nobody).
var leader_id: int = 0
var leader_label: String = ""
## Called with each guest (Worker) as they arrive.
var on_arrival: Callable


func _init(gathering_place: PlacedBuilding, there_label: String = "At a gathering", walking_label: String = "Going to a gathering") -> void:
	place = gathering_place
	label = there_label
	going_label = walking_label


func invites(worker: Worker) -> bool:
	return guest_ids.is_empty() or guest_ids.has(worker.settler_id)
