class_name Squads
extends RefCounted
## The groups the player saved under number keys, as settler ids. Kept with the save; no game
## rule reads them.

const COUNT := 5

var _slots: Dictionary[int, Array] = {}


## Remembers these settlers under slot 1 to COUNT.
func store(slot: int, members: Array) -> void:
	if slot >= 1 and slot <= COUNT:
		_slots[slot] = members.duplicate()


## The settler ids in this slot (empty = none saved).
func ids(slot: int) -> Array:
	return _slots.get(slot, [])


## Plain data for the save file.
func to_dictionary() -> Dictionary:
	var result := {}
	for slot in _slots:
		result[str(slot)] = _slots[slot].duplicate()
	return result


## Older saves have none.
func read(data: Variant) -> void:
	_slots.clear()
	if not (data is Dictionary):
		return
	for key in data:
		if data[key] is Array:
			store(int(str(key)), (data[key] as Array).map(func(id: Variant) -> int: return int(id)))
