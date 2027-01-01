class_name RecallOutpostCommand
extends Command
## "Call them home": closes the outpost in this world cell.

var _caravans: CaravanSystem
var cell: Vector2i


func _init(caravans: CaravanSystem, spot: Vector2i) -> void:
	_caravans = caravans
	cell = spot


func is_valid(_state: GameState) -> bool:
	return not _caravans.outpost_at(cell).is_empty()


func apply(_state: GameState) -> void:
	_caravans.recall(cell)
