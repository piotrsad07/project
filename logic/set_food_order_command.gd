class_name SetFoodOrderCommand
extends Command
## "Eat the food in this order." Valid only for a list of different foods.

## First eaten first.
var foods: Array[ResourceDef]


func _init(new_order: Array[ResourceDef]) -> void:
	foods = new_order.duplicate()


func is_valid(_state: GameState) -> bool:
	var seen: Array[ResourceDef] = []
	for food in foods:
		if food == null or food.food_value <= 0.0 or seen.has(food):
			return false
		seen.append(food)
	return not foods.is_empty()


func apply(state: GameState) -> void:
	state.food_order.set_order(foods)
