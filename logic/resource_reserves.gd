class_name ResourceReserves
extends RefCounted
## The "keep back" amounts the player set in the Stores scroll. Workshops never use the stores
## below this amount and it is never sold. Eating, heating, building and animal feed ignore it.
## GameState owns one. Goods not listed keep back nothing.

signal changed

var _amounts: Dictionary[ResourceDef, int] = {}


## How many of this good are kept back.
func of(resource: ResourceDef) -> int:
	return _amounts.get(resource, 0)


## Use execute(SetReserveCommand) in play.
func set_amount(resource: ResourceDef, amount: int) -> void:
	if amount > 0:
		_amounts[resource] = amount
	else:
		_amounts.erase(resource)
	changed.emit()


## How much the stores hold above the kept-back amount (never below 0).
func spare(stockpile: StockpileService, resource: ResourceDef) -> int:
	return maxi(stockpile.total(resource) - of(resource), 0)


## For the save file, as {resource_id: amount}.
func to_dictionary() -> Dictionary:
	var result := {}
	for resource in _amounts:
		result[String(resource.id)] = _amounts[resource]
	return result


## Goods the game no longer knows are left out.
func read(data: Variant, find: Callable) -> void:
	_amounts.clear()
	var saved: Dictionary = data if data is Dictionary else {}
	for id in saved:
		var resource: ResourceDef = find.call(StringName(str(id)))
		if resource != null and int(saved[id]) > 0:
			_amounts[resource] = int(saved[id])
	changed.emit()
