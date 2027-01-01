class_name RaidCaravanCommand
extends Command
## "Raid": these armed settlers go after a neighbour village's caravan.

var _caravans: CaravanSystem
var place: int
var ids: Array


func _init(caravans: CaravanSystem, place_id: int, member_ids: Array) -> void:
	_caravans = caravans
	place = place_id
	ids = member_ids


func is_valid(_state: GameState) -> bool:
	return _caravans.raid_problem(place, ids).is_empty()


func apply(_state: GameState) -> void:
	_caravans.raid(place, ids)
