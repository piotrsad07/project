class_name FoundOutpostCommand
extends Command
## "Set off": these settlers start an outpost in this world cell.

var _caravans: CaravanSystem
var cell: Vector2i
var ids: Array


func _init(caravans: CaravanSystem, spot: Vector2i, member_ids: Array) -> void:
	_caravans = caravans
	cell = spot
	ids = member_ids


func is_valid(_state: GameState) -> bool:
	return _caravans.found_problem(cell, ids).is_empty()


func apply(_state: GameState) -> void:
	_caravans.found(cell, ids)
