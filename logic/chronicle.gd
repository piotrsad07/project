class_name Chronicle
extends RefCounted
## The village chronicle: everything worth remembering, oldest first.
## Any feature adds a line with state.chronicle.add(kind, text, [settlers]). No nodes.

signal entry_added(entry: ChronicleEntry)

var def: ChronicleDef = preload("res://data/chronicle.tres")
var entries: Array[ChronicleEntry] = []
## Harvests already written down, as "<crop id>:<year>" (see ChronicleRecorder).
var recorded_harvests: Dictionary[String, bool] = {}
var _state_ref: WeakRef


func _init(game_state: GameState) -> void:
	_state_ref = weakref(game_state)


## Writes a line dated today. `people` are the settlers it is about (may be empty).
func add(kind: StringName, text: String, people: Array[Worker] = []) -> ChronicleEntry:
	var state := _state_ref.get_ref() as GameState
	var entry := ChronicleEntry.new(state.clock.day(), kind, text)
	for worker in people:
		if worker != null:
			entry.people.append(worker.settler_id)
	entries.append(entry)
	trim()
	entry_added.emit(entry)
	return entry


## Brings the chronicle down to `max_entries`: minor lines go first, then the oldest of the
## rest. Lines of `kept_kinds` always stay.
func trim() -> void:
	var excess := entries.size() - def.max_entries
	if excess <= 0:
		return
	for minor_only: bool in [true, false]:
		var left: Array[ChronicleEntry] = []
		for entry in entries:
			var droppable := def.minor_kinds.has(entry.kind) if minor_only else not def.kept_kinds.has(entry.kind)
			if excess > 0 and droppable:
				excess -= 1
			else:
				left.append(entry)
		entries = left


## This settler's life story: every line about them, oldest first.
func entries_about(settler_id: int) -> Array[ChronicleEntry]:
	var result: Array[ChronicleEntry] = []
	for entry in entries:
		if entry.is_about(settler_id):
			result.append(entry)
	return result


func has_entry(kind: StringName, settler_id: int) -> bool:
	for entry in entries:
		if entry.kind == kind and entry.is_about(settler_id):
			return true
	return false
