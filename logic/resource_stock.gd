class_name ResourceStock
extends RefCounted
## How much wood, stone and food the player has.
## Amounts are whole numbers and never go below zero.
## A "cost" or "amounts" is a Dictionary like {Kind.WOOD: 30, Kind.STONE: 10}.

## Sent whenever any amount changes (so UI can update).
signal changed

enum Kind { WOOD, STONE, FOOD }

var _amounts: Dictionary[int, int] = {Kind.WOOD: 0, Kind.STONE: 0, Kind.FOOD: 0}


func get_amount(kind: Kind) -> int:
	return _amounts[kind]


## Adds resources. Negative amounts are not allowed (use spend() to take away).
func add(amounts: Dictionary[int, int]) -> bool:
	if not _all_non_negative(amounts):
		return false
	for kind in amounts:
		_amounts[kind] += amounts[kind]
	changed.emit()
	return true


## True if there is at least this much of every resource in the cost.
func can_afford(cost: Dictionary[int, int]) -> bool:
	return missing(cost).is_empty()


## How much of each resource is short, e.g. {Kind.WOOD: 20}. Empty if affordable.
func missing(cost: Dictionary[int, int]) -> Dictionary[int, int]:
	var result: Dictionary[int, int] = {}
	for kind in cost:
		var short: int = cost[kind] - _amounts[kind]
		if short > 0:
			result[kind] = short
	return result


## Takes the cost away. All or nothing: if anything is short, nothing changes
## and it returns false.
func spend(cost: Dictionary[int, int]) -> bool:
	if not _all_non_negative(cost) or not can_afford(cost):
		return false
	for kind in cost:
		_amounts[kind] -= cost[kind]
	changed.emit()
	return true


## What a building of this type costs.
static func cost_of(type: BuildingType) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	if type.wood_cost > 0:
		cost[Kind.WOOD] = type.wood_cost
	if type.stone_cost > 0:
		cost[Kind.STONE] = type.stone_cost
	if type.food_cost > 0:
		cost[Kind.FOOD] = type.food_cost
	return cost


## Lower-case name of a resource, e.g. "wood".
static func kind_name(kind: int) -> String:
	return (Kind.keys()[kind] as String).to_lower()


static func _all_non_negative(amounts: Dictionary[int, int]) -> bool:
	for kind in amounts:
		if amounts[kind] < 0:
			return false
	return true
