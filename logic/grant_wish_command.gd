class_name GrantWishCommand
extends Command
## "Give a settler what they wished for."

var index: int


func _init(wish_index: int) -> void:
	index = wish_index


func is_valid(state: GameState) -> bool:
	if index < 0 or index >= state.life.wishes.size() or state.rules.life == null:
		return false
	var cost := _cost(state)
	return not cost.is_empty() and state.stockpile.can_afford(cost)


func apply(state: GameState) -> void:
	var settler_id: int = state.life.wishes[index]["id"]
	state.stockpile.spend(_cost(state))
	state.life.wishes.remove_at(index)
	state.wish_granted.emit(settler_id)


func _cost(state: GameState) -> Dictionary[ResourceDef, int]:
	var cost: Dictionary[ResourceDef, int] = {}
	var wish := state.life.wishes[index]
	for resource in state.rules.life.wish_goods:
		if String(resource.id) == wish["resource"]:
			cost[resource] = wish["amount"]
	return cost
