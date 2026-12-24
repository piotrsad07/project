class_name SaveLetterSerializer
extends RefCounted
## The letter box <-> Dictionary: {"waiting": id or "", "next_day": int, "seen": [id, ...],
## "answered": [{"id", "day", "choice", "story"}]}.
## Saves from before letters have no entry and load with an untouched box.


static func write(box: LetterBox) -> Dictionary:
	return {
		"waiting": String(box.waiting_id),
		"next_day": box.next_day,
		"seen": box.seen.map(func(id: StringName) -> String: return String(id)),
		"answered": box.answered.map(func(past: AnsweredLetter) -> Dictionary:
			return {"id": String(past.letter_id), "day": past.day, "choice": past.choice_label, "story": past.story}),
	}


static func apply(data: Dictionary, box: LetterBox) -> void:
	box.waiting_id = StringName(str(data.get("waiting", "")))
	box.next_day = int(data.get("next_day", 0))
	box.seen.clear()
	for id in data.get("seen", []):
		box.seen.append(StringName(str(id)))
	box.answered.clear()
	for saved: Dictionary in data.get("answered", []):
		box.remember(StringName(str(saved.get("id", ""))), int(saved.get("day", 1)), str(saved.get("choice", "")),
				str(saved.get("story", "")))
