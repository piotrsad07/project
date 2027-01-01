class_name SaveSlots
extends RefCounted
## The save files in user://saves/: one JSON file per slot (the slot name is the file name).
## No nodes. The pause menu lists them; K and L use the slot called "quicksave".

const DIR: String = "user://saves"
const QUICK_NAME: String = "quicksave"
const MAX_NAME_LENGTH: int = 40
const RANKS: RankCatalog = preload("res://data/rank_catalog.tres")
## Characters a file name must not contain (replaced by "_").
const BAD_CHARACTERS: String = "\\/:*?\"<>|.\t\n\r"


## A safe slot name: trimmed, bad characters turned into "_", at most MAX_NAME_LENGTH long.
## "" if nothing usable is left.
static func sanitize(raw_name: String) -> String:
	var cleaned := raw_name.strip_edges()
	for character in BAD_CHARACTERS:
		cleaned = cleaned.replace(character, "_")
	cleaned = cleaned.substr(0, MAX_NAME_LENGTH).strip_edges()
	if cleaned.replace("_", "").is_empty():
		return ""
	return cleaned


## The file path of a slot ("" for a name with nothing usable).
static func slot_path(slot_name: String) -> String:
	var safe := sanitize(slot_name)
	if safe.is_empty():
		return ""
	return "%s/%s.json" % [DIR, safe]


static func exists(slot_name: String) -> bool:
	var path := slot_path(slot_name)
	return not path.is_empty() and FileAccess.file_exists(path)


static func delete(slot_name: String) -> bool:
	var path := slot_path(slot_name)
	if path.is_empty() or not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK


## Every save file, newest first. Each entry: {"slot": file name without .json, "name": the name
## shown, "when": "Day 2, 12:00" (game time), "saved_at": unix seconds, "valid": false if the file
## is damaged or from another version (it can be deleted but not loaded), "people": settlers (-1
## unknown), "rank": the village rank's name ("" for saves from before ranks), "picture": base64
## PNG ("" for none)}.
static func list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(DIR):
		return result   # nothing saved yet
	for file_name in DirAccess.get_files_at(DIR):
		if file_name.get_extension() == "json":
			result.append(_read_entry(file_name.get_basename()))
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["saved_at"] > b["saved_at"])
	return result


static func _read_entry(slot_name: String) -> Dictionary:
	var path := "%s/%s.json" % [DIR, slot_name]
	var entry := {"slot": slot_name, "name": slot_name, "when": "", "saved_at": FileAccess.get_modified_time(path),
			"valid": false, "people": -1, "rank": "", "picture": "",
			"village": VillageIdentity.new()}
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(FileAccess.get_file_as_string(path)) == OK else null   # no error spam for damaged files
	if not (parsed is Dictionary) or not SaveLoadService.is_supported_version(SaveLoadService.read_version(parsed)):
		return entry
	entry["valid"] = true
	entry["village"] = VillageIdentity.from_dictionary(parsed.get("village"))
	var workers: Variant = parsed.get("workers")
	if workers is Array:
		entry["people"] = workers.size()
	var rank := RANKS.index_of(StringName(str(parsed.get("rank", ""))))
	if rank >= 0:
		entry["rank"] = RANKS.ranks[rank].display_name
	var meta: Variant = parsed.get("meta", {})
	if meta is Dictionary:
		var shown := str(meta.get("name", "")).strip_edges()
		entry["name"] = shown if not shown.is_empty() else slot_name
		entry["when"] = str(meta.get("when", ""))
		entry["picture"] = str(meta.get("picture", ""))
		var saved_at: Variant = meta.get("saved_at")
		if saved_at is int or saved_at is float:
			entry["saved_at"] = int(saved_at)
	return entry
