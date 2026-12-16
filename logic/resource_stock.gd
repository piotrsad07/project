class_name ResourceStock
extends RefCounted
## How much of each resource the player has. Works with any ResourceDef,
## so new resources need no code changes. Amounts are whole numbers, never below zero.
## A "cost" or "amounts" is a Dictionary like {wood_def: 30, stone_def: 10}.

## Sent whenever any amount changes (so UI can update).
signal changed

var _amounts: Dictionary[ResourceDef, int] = {}


func get_amount(resource: ResourceDef) -> int:
	return _amounts.get(resource, 0)


## Adds resources. Negative amounts are not allowed (use spend() to take away).
func add(amounts: Dictionary[ResourceDef, int]) -> bool:
	if not _all_non_negative(amounts):
		return false
	for resource in amounts:
		_amounts[resource] = get_amount(resource) + amounts[resource]
	changed.emit()
	return true


## True if there is at least this much of every resource in the cost.
func can_afford(cost: Dictionary[ResourceDef, int]) -> bool:
	return missing(cost).is_empty()


## How much of each resource is short, e.g. {wood_def: 20}. Empty if affordable.
func missing(cost: Dictionary[ResourceDef, int]) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in cost:
		var short: int = cost[resource] - get_amount(resource)
		if short > 0:
			result[resource] = short
	return result


## Takes the cost away. All or nothing: if anything is short, nothing changes
## and it returns false.
func spend(cost: Dictionary[ResourceDef, int]) -> bool:
	if not _all_non_negative(cost) or not can_afford(cost):
		return false
	for resource in cost:
		_amounts[resource] = get_amount(resource) - cost[resource]
	changed.emit()
	return true


## Text such as "50 wood, 20 stone" for a list of amounts (or "free" if empty).
static func describe(amounts: Dictionary[ResourceDef, int]) -> String:
	var parts: PackedStringArray = []
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], resource.display_name.to_lower()])
	return ", ".join(parts) if not parts.is_empty() else "free"


static func _all_non_negative(amounts: Dictionary[ResourceDef, int]) -> bool:
	for resource in amounts:
		if amounts[resource] < 0:
			return false
	return true
