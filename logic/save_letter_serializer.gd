class_name SaveLetterSerializer
extends RefCounted
## The letter box <-> Dictionary: {"waiting": id or "", "next_day": int, "seen": [id, ...]}.
## Saves from before letters have no entry and load with an untouched box.


static func write(box: LetterBox) -> Dictionary:
	return {
		"waiting": String(box.waiting_id),
		"next_day": box.next_day,
		"seen": box.seen.map(func(id: StringName) -> String: return String(id)),
	}


static func apply(data: Dictionary, box: LetterBox) -> void:
	box.waiting_id = StringName(str(data.get("waiting", "")))
	box.next_day = int(data.get("next_day", 0))
	box.seen.clear()
	for id in data.get("seen", []):
		box.seen.append(StringName(str(id)))
