class_name MessageLog
extends RefCounted
## The village news the player has been told, oldest first. GameState owns one
## (`GameState.messages`). `add` also tells the screen to show the message. No nodes.

## `who` and `where` may be null.
signal added(entry: MessageEntry, who: Worker, where: PlacedBuilding)

var def: MessageLogDef = preload("res://data/message_log.tres")
var entries: Array[MessageEntry] = []
var _state_ref: WeakRef


func _init(game_state: GameState) -> void:
	_state_ref = weakref(game_state)


func add(kind: StringName, text: String, who: Worker = null, where: PlacedBuilding = null) -> MessageEntry:
	var state := _state_ref.get_ref() as GameState
	var entry := MessageEntry.new()
	entry.day = state.clock.day()
	entry.hour = state.clock.hour()
	entry.kind = kind
	entry.text = text
	if who != null:
		entry.settler_id = who.settler_id
	if where != null:
		entry.cell = where.grid_position
	entries.append(entry)
	trim()
	added.emit(entry, who, where)
	return entry


## Drops the oldest lines over the limit.
func trim() -> void:
	while entries.size() > maxi(def.capacity, 0):
		entries.remove_at(0)
