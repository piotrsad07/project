class_name StockpileService
extends RefCounted
## The one place that knows how much of each resource the player has: the goods stored in
## piles on the ground and in
## their warehouses (`is_pile` and `is_warehouse` buildings). There is no separate counter: it reads
## the warehouses' own storage, so a delivery by a worker changes the total at once.
##
## Not counted: goods waiting in producers (woodcutters and so on), goods already promised
## to a pickup job, and goods a worker is carrying.
## Building costs are paid from here, piles first (they are only temporary storage), then
## warehouses. Refunds and added goods only go into warehouses. All checks are all or nothing.
## A "cost" or "amounts" is a Dictionary like {wood_def: 30, stone_def: 10}.

## Sent when any total may have changed: a delivery, a spend, an add, goods promised or
## released, or a warehouse placed or removed. One command sends it once, however many
## warehouses it touches.
signal changed

var _warehouses: Array[PlacedBuilding] = []
## Piles of goods left on the ground by demolished warehouses.
var _piles: Array[PlacedBuilding] = []
## While above 0, changes are collected and announced once at the end.
var _batch_depth: int = 0
var _changed_while_batching: bool = false


## Called by GameState for every new building.
func on_building_placed(building: PlacedBuilding) -> void:
	if building.type.is_warehouse:
		_warehouses.append(building)
	elif building.type.is_pile:
		_piles.append(building)
	else:
		return
	building.storage.changed.connect(_on_storage_changed)
	_announce()


## Called by GameState for every removed building.
func on_building_removed(building: PlacedBuilding) -> void:
	if not _warehouses.has(building) and not _piles.has(building):
		return
	_warehouses.erase(building)
	_piles.erase(building)
	building.storage.changed.disconnect(_on_storage_changed)
	_announce()


## Piles and warehouses, in the order goods are taken from them: piles first.
func _sources() -> Array[PlacedBuilding]:
	return _piles + _warehouses


## The piles on the ground, oldest first.
func piles() -> Array[PlacedBuilding]:
	return _piles.duplicate()


## The warehouses, in the order they were built.
func warehouses() -> Array[PlacedBuilding]:
	return _warehouses.duplicate()


## How much of a resource the player has: what the piles and warehouses hold that no job has claimed.
func total(resource: ResourceDef) -> int:
	var sum := 0
	for warehouse in _sources():
		sum += warehouse.storage.available_to_take(resource)
	return sum


## True if there is at least this much of every resource in the cost.
func can_afford(cost: Dictionary[ResourceDef, int]) -> bool:
	return missing(cost).is_empty()


## How much of each resource is short, e.g. {wood_def: 20}. Empty if affordable.
func missing(cost: Dictionary[ResourceDef, int]) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in cost:
		var short: int = cost[resource] - total(resource)
		if short > 0:
			result[resource] = short
	return result


## Takes the cost out of the piles first, then the warehouses (the first ones first). All or nothing: if anything
## is short, or an amount is negative, nothing changes, nothing is sent, and it returns false.
func spend(cost: Dictionary[ResourceDef, int]) -> bool:
	if not _all_non_negative(cost) or not can_afford(cost):
		return false
	_begin()
	for resource in cost:
		var left: int = cost[resource]
		for warehouse in _sources():
			if left <= 0:
				break
			left -= warehouse.storage.remove_available(resource, left)
	_end()
	return true


## How much of each amount would fit in the warehouses' free room right now.
func room_for(amounts: Dictionary[ResourceDef, int]) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in amounts:
		var room := 0
		for warehouse in _warehouses:
			room += warehouse.storage.free_space(resource)
		var fits := mini(amounts[resource], room)
		if fits > 0:
			result[resource] = fits
	return result


## True if all of it fits in the warehouses.
func can_store(amounts: Dictionary[ResourceDef, int]) -> bool:
	var fits := room_for(amounts)
	for resource in amounts:
		if amounts[resource] > 0 and fits.get(resource, 0) < amounts[resource]:
			return false
	return true


## Puts goods into warehouses that have room (the first ones first). Whatever doesn't fit is
## not stored: it is returned, so the caller can decide what happens to it.
func add(amounts: Dictionary[ResourceDef, int]) -> Dictionary[ResourceDef, int]:
	var leftover: Dictionary[ResourceDef, int] = {}
	if not _all_non_negative(amounts):
		return amounts.duplicate()
	_begin()
	for resource in amounts:
		var left: int = amounts[resource]
		for warehouse in _warehouses:
			if left <= 0:
				break
			left -= warehouse.storage.deposit(resource, left)
		if left > 0:
			leftover[resource] = left
	_end()
	return leftover


## Text such as "50 wood, 20 stone" for a list of amounts (or "free" if empty).
static func describe(amounts: Dictionary[ResourceDef, int]) -> String:
	var parts: PackedStringArray = []
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], resource.display_name.to_lower()])
	return ", ".join(parts) if not parts.is_empty() else "free"


func _begin() -> void:
	_batch_depth += 1


func _end() -> void:
	_batch_depth -= 1
	if _batch_depth == 0 and _changed_while_batching:
		_changed_while_batching = false
		changed.emit()


func _on_storage_changed() -> void:
	_announce()


func _announce() -> void:
	if _batch_depth > 0:
		_changed_while_batching = true
	else:
		changed.emit()


static func _all_non_negative(amounts: Dictionary[ResourceDef, int]) -> bool:
	for resource in amounts:
		if amounts[resource] < 0:
			return false
	return true
