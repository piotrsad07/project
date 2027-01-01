class_name PayForPeaceCommand
extends Command
## "Pay them to stop": silver ends a hostile neighbour's raids, or its war.

var place_id: int


func _init(neighbour: int) -> void:
	place_id = neighbour


func is_valid(state: GameState) -> bool:
	var numbers: RegionDef = load("res://data/region.tres")
	var place := state.region.place(place_id)
	return place != null and place.alive() and numbers.sends_raiders(place.opinion) \
			and state.treasury.can_pay(numbers.peace_price(place.opinion))


func apply(state: GameState) -> void:
	var numbers: RegionDef = load("res://data/region.tres")
	var place := state.region.place(place_id)
	state.treasury.pay(numbers.peace_price(place.opinion))
	RegionSystem.change_opinion(state, place, numbers.peace_opinion - place.opinion)
