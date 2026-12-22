class_name FoodOrder
extends RefCounted
## Which food settlers eat first. Until the player moves something, foods follow the
## `eat_order` number in their data file. After that the player's list counts.

signal changed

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
