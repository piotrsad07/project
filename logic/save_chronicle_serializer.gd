class_name SaveChronicleSerializer
extends RefCounted
## The village chronicle <-> Dictionary:
## {"entries": [{"day": int, "kind": String, "text": String, "people": [settler id]}],
## "harvests": ["<crop id>:<year>"]}. Older saves have none and load with an empty chronicle.


static func write(chronicle: Chronicle) -> Dictionary:
	var entries: Array = []
	for entry in chronicle.entries:
		entries.append({"day": entry.day, "kind": String(entry.kind), "text": entry.text, "people": entry.people.duplicate()})
	return {"entries": entries, "harvests": chronicle.recorded_harvests.keys()}


static func apply(data: Dictionary, chronicle: Chronicle) -> void:
	chronicle.entries.clear()
	chronicle.recorded_harvests.clear()
	for saved: Dictionary in data.get("entries", []):
		var entry := ChronicleEntry.new(int(saved.get("day", 1)), StringName(saved.get("kind", "")), String(saved.get("text", "")))
		for id in saved.get("people", []):
			entry.people.append(int(id))
		chronicle.entries.append(entry)
	chronicle.trim()
	for key in data.get("harvests", []):
		chronicle.recorded_harvests[String(key)] = true
