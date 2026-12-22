class_name SetMixFoodsCommand
extends Command
## "Mix foods" on or off: with it on, settlers avoid what they just ate (see FoodOrder).

var mix: bool


func _init(mix_foods: bool) -> void:
	mix = mix_foods


func is_valid(_state: GameState) -> bool:
	return true


func apply(state: GameState) -> void:
	state.food_order.set_mix(mix)
