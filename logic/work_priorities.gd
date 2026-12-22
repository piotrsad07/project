class_name WorkPriorities
extends RefCounted
## One settler's priorities for helping out when they have no work of their own: build at
## construction sites, haul goods and clear marked trees and stumps. 1 is done first, OFF never.
## Saved with the worker.

enum Kind { BUILD, HAUL, CLEAR }

const OFF := 0
## Names used in saves, in Kind order.
const KEYS: Array[String] = ["build", "haul", "clear"]
const DEF: WorkPrioritiesDef = preload("res://data/work_priorities.tres")

var _levels: Array[int] = [DEF.build, DEF.haul, DEF.clear]


func level_of(kind: Kind) -> int:
	return _levels[kind]


func set_level(kind: Kind, level: int) -> void:
	_levels[kind] = clampi(level, OFF, DEF.levels)


## The level after this one: 1, 2, 3, off, 1...
func next_level(kind: Kind) -> int:
	return (_levels[kind] + 1) % (DEF.levels + 1)


## The kinds of work in the order to try them: one list per priority number, best first.
## Kinds that are off are in none.
func groups() -> Array[Array]:
	var result: Array[Array] = []
	for level in range(1, DEF.levels + 1):
		var group: Array = []
		for kind: int in Kind.values():
			if _levels[kind] == level:
				group.append(kind)
		if not group.is_empty():
			result.append(group)
	return result


## For saving: {"build": 2, "haul": 2, "clear": 3}.
func to_dictionary() -> Dictionary:
	var result := {}
	for kind: int in Kind.values():
		result[KEYS[kind]] = _levels[kind]
	return result


## Keeps the default for anything the save doesn't have.
func load_dictionary(data: Dictionary) -> void:
	for kind: int in Kind.values():
		set_level(kind as Kind, int(data.get(KEYS[kind], _levels[kind])))
