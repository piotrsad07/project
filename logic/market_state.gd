class_name MarketState
extends RefCounted
## What market day has to remember between visits and in the save: the player's "keep at
## least" amounts, and what the merchant of the current visit has left. GameState owns one.

signal changed

## Good -> amount never sold. Goods not listed use ResourceDef.keep_default.
var keep: Dictionary[ResourceDef, int] = {}
## The day `purse` and `stock` belong to (0 = nobody has traded yet).
var visit_day: int = 0
## Silver the merchant still has.
var purse: int = 0
## Good -> amount the merchant still has to sell.
var stock: Dictionary[ResourceDef, int] = {}


func keep_of(resource: ResourceDef) -> int:
	return keep.get(resource, resource.keep_default)


## Use execute(SetKeepAmountCommand) in play.
func set_keep(resource: ResourceDef, amount: int) -> void:
	keep[resource] = amount
	changed.emit()


## For the save file.
func to_dictionary() -> Dictionary:
	return {"keep": _written(keep), "visit_day": visit_day, "purse": purse, "stock": _written(stock)}


func read(data: Variant, find: Callable) -> void:
	var saved: Dictionary = data if data is Dictionary else {}
	visit_day = int(saved.get("visit_day", 0))
	purse = maxi(int(saved.get("purse", 0)), 0)
	keep = _parsed(saved.get("keep", {}), find)
	stock = _parsed(saved.get("stock", {}), find)
	changed.emit()


static func _written(amounts: Dictionary[ResourceDef, int]) -> Dictionary:
	var result := {}
	for resource in amounts:
		result[String(resource.id)] = amounts[resource]
	return result


## Goods the game no longer knows are left out.
static func _parsed(data: Dictionary, find: Callable) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for id in data:
		var resource: ResourceDef = find.call(StringName(str(id)))
		if resource != null:
			result[resource] = maxi(int(data[id]), 0)
	return result
