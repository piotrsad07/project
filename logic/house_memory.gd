class_name HouseMemory
extends RefCounted
## Every house remembers who was born, lived and died there (PlacedBuilding.past). One entry per
## settler and house: {"id", "name", "from": day, "to": day (0 = still here), "born": bool,
## "end": "" / "moved" / "died" / "left"}. It goes when the house is demolished or burns. No nodes.

const MOVED := "moved"
const DIED := "died"
const LEFT := "left"

## Somebody's memory changed.
signal changed

var def: TiesDef
var _state: GameState
var _system: WorkerSystem


func _init(ties_def: TiesDef, state: GameState, system: WorkerSystem) -> void:
	def = ties_def
	_state = state
	_system = system


static func entry_of(house: PlacedBuilding, settler_id: int) -> Dictionary:
	if house != null:
		for entry in house.past:
			if entry["id"] == settler_id:
				return entry
	return {}


static func born_in(house: PlacedBuilding, settler_id: int) -> bool:
	return entry_of(house, settler_id).get("born", false)


static func has_birth(house: PlacedBuilding) -> bool:
	return house.past.any(func(entry: Dictionary) -> bool: return entry["born"])


## Writes down who moved in and out since the last call.
func sync() -> void:
	var different := false
	var present := {}   # house -> {settler_id: true}
	for worker in _system.workers:
		var house := worker.home
		if house == null or not house.type.is_house():
			continue
		if not present.has(house):
			present[house] = {}
		present[house][worker.settler_id] = true
		different = _arrive(house, worker) or different
	for house in _state.buildings:
		for entry in house.past:
			if entry["end"] == "" and not present.get(house, {}).has(entry["id"]):
				entry["to"] = _state.clock.day()
				entry["end"] = MOVED
				different = true
	if different:
		changed.emit()


## A settler who lived in `house` died or left the village (`how` is DIED or LEFT).
func record_end(house: PlacedBuilding, worker: Worker, how: String) -> void:
	var entry := entry_of(house, worker.settler_id)
	if entry.is_empty():
		return
	entry["name"] = worker.display_name
	entry["to"] = _state.clock.day()
	entry["end"] = how
	changed.emit()


## True if the house did not already count this settler as living there.
func _arrive(house: PlacedBuilding, worker: Worker) -> bool:
	var entry := entry_of(house, worker.settler_id)
	if not entry.is_empty():
		if entry["end"] == "":
			return false
		entry["end"] = ""
		entry["to"] = 0
		return true
	house.past.append({"id": worker.settler_id, "name": worker.display_name, "from": _state.clock.day(),
			"to": 0, "born": worker.mother_id != 0 and worker.age == 0 and worker.year_days == 0, "end": ""})
	_trim(house)
	return true


## Forgets the oldest who only passed through.
func _trim(house: PlacedBuilding) -> void:
	var index := 0
	while house.past.size() > def.house_memory_size and index < house.past.size():
		if house.past[index]["end"] == MOVED and not house.past[index]["born"]:
			house.past.remove_at(index)
		else:
			index += 1
