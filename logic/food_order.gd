class_name FoodOrder
extends RefCounted
## Which food settlers eat first. Until the player moves something, foods follow the
## `eat_order` number in their data file. After that the player's list counts.

signal changed

## How many of the last meals the "Mix foods" switch avoids repeating.
const AVOID_MEALS := 2

## True = a settler skips what they just ate, if another kind of food is there.
var mix: bool = true

## Food ids as the player arranged them, first eaten first. Empty = never changed.
var _ids: Array[StringName] = []


## The given foods, first eaten first. A food the player's list doesn't know yet (added to the
## game later) goes in front of the first listed food with a higher `eat_order`.
func ordered(foods: Array[ResourceDef]) -> Array[ResourceDef]:
	var by_id: Dictionary = {}
	for food in foods:
		by_id[food.id] = food
	var result: Array[ResourceDef] = []
	for id in _ids:
		if by_id.has(id):
			result.append(by_id[id])
	var unlisted := foods.filter(func(food: ResourceDef) -> bool: return not _ids.has(food.id))
	unlisted.sort_custom(func(a: ResourceDef, b: ResourceDef) -> bool:
		return a.eat_order < b.eat_order if a.eat_order != b.eat_order else String(a.id) < String(b.id))
	for food: ResourceDef in unlisted:
		var at := 0
		while at < result.size() and result[at].eat_order <= food.eat_order:
			at += 1
		result.insert(at, food)
	return result


## `ordered` for one settler: with "Mix foods" on, when the first food was in their last
## meals, the first other kind (that counts as variety) goes in front of it.
func for_settler(foods: Array[ResourceDef], recent: Array[ResourceDef]) -> Array[ResourceDef]:
	var result := ordered(foods)
	if not mix or result.is_empty():
		return result
	var just_eaten := recent.slice(-AVOID_MEALS)
	if not just_eaten.has(result[0]):
		return result
	for food in result:
		if food.adds_variety and not just_eaten.has(food):
			result.erase(food)
			result.push_front(food)
			break
	return result


func set_mix(on: bool) -> void:
	mix = on
	changed.emit()


## Remembers the player's list. Use execute(SetFoodOrderCommand).
func set_order(foods: Array[ResourceDef]) -> void:
	_ids.clear()
	for food in foods:
		_ids.append(food.id)
	changed.emit()


## For the save file.
func to_array() -> Array[String]:
	var result: Array[String] = []
	for id in _ids:
		result.append(String(id))
	return result


func read(ids: Variant) -> void:
	_ids.clear()
	if ids is Array:
		for id in ids:
			_ids.append(StringName(str(id)))
	changed.emit()
