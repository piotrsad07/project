class_name SaveMessageSerializer
extends RefCounted
## The message log <-> list of {"day", "hour", "kind", "text", "who", "cell": [x, y]}.
## Older saves have none and load with an empty log.


static func write(messages: MessageLog) -> Array:
	var result: Array = []
	for entry in messages.entries:
		result.append({"day": entry.day, "hour": entry.hour, "kind": String(entry.kind), "text": entry.text,
				"who": entry.settler_id, "cell": [entry.cell.x, entry.cell.y]})
	return result


static func apply(data: Array, messages: MessageLog) -> void:
	messages.entries.clear()
	for saved: Dictionary in data:
		var entry := MessageEntry.new()
		entry.day = int(saved.get("day", 1))
		entry.hour = int(saved.get("hour", 0))
		entry.kind = StringName(str(saved.get("kind", "village")))
		entry.text = str(saved.get("text", ""))
		entry.settler_id = int(saved.get("who", 0))
		var cell: Array = saved.get("cell", [])
		if cell.size() >= 2:
			entry.cell = Vector2i(int(cell[0]), int(cell[1]))
		messages.entries.append(entry)
	messages.trim()
