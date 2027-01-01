class_name SendCaravanCommand
extends Command
## "Set off": these settlers take goods to a neighbour village and bring others back.

var _caravans: CaravanSystem
var place: int
var give: Dictionary[ResourceDef, int]
var take: Dictionary[ResourceDef, int]
var ids: Array


func _init(caravans: CaravanSystem, place_id: int, goods_given: Dictionary[ResourceDef, int],
		goods_taken: Dictionary[ResourceDef, int], member_ids: Array) -> void:
	_caravans = caravans
	place = place_id
	give = goods_given
	take = goods_taken
	ids = member_ids


func is_valid(_state: GameState) -> bool:
	return _caravans.trade_problem(place, give, take, ids).is_empty()


func apply(_state: GameState) -> void:
	_caravans.send_trade(place, give, take, ids)
