class_name EscortFamilyCommand
extends Command
## "Set off": these armed settlers fetch the family that asked for an escort.

var _caravans: CaravanSystem
var ids: Array


func _init(caravans: CaravanSystem, member_ids: Array) -> void:
	_caravans = caravans
	ids = member_ids


func is_valid(_state: GameState) -> bool:
	return _caravans.escort_problem(ids).is_empty()


func apply(_state: GameState) -> void:
	_caravans.escort(ids)
