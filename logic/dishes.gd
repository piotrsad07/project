class_name Dishes
extends RefCounted
## Which dishes a bakery knows and which it bakes next. A dish is known while a worker assigned
## there is skilled enough, so nothing extra is saved. No nodes.


static func known(state: GameState, building: PlacedBuilding) -> Array[DishDef]:
	var result: Array[DishDef] = []
	for dish in building.type.dishes:
		if state.assigned_workers(building).any(func(worker: Worker) -> bool:
				return worker.skills.level(dish.skill) >= dish.invent_level):
			result.append(dish)
	return result


## The dish to bake now: a known one with its ingredient inside, room for `amount` and no
## reached limit; of several, the one the village has least of. Null = the plain loaf.
static func pick(state: GameState, building: PlacedBuilding, amount: int) -> DishDef:
	var best: DishDef = null
	for dish in known(state, building):
		if building.storage.available_to_take(dish.ingredient) < dish.ingredient_amount \
				or building.storage.free_space(dish.dish) < amount or state.orders.is_limit_reached(dish.dish):
			continue
		if best == null or state.stockpile.total(dish.dish) < state.stockpile.total(best.dish):
			best = dish
	return best
