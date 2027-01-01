class_name VillageIdentity
extends RefCounted
## The village's name and banner, chosen with New game and kept in its save. The banner's
## numbers pick from BannerChoicesDef.

const USUAL_NAME := "Thornvale"
const MAX_NAME_LENGTH := 14

var village_name: String = USUAL_NAME
var cloth: int = 0
var trim: int = 0
var pattern: int = 0
var emblem: int = 0


func to_dictionary() -> Dictionary:
	return {"name": village_name, "cloth": cloth, "trim": trim, "pattern": pattern, "emblem": emblem}


## From a save, which may be old, edited or a friend's: anything odd gives the usual.
static func from_dictionary(data: Variant) -> VillageIdentity:
	var result := VillageIdentity.new()
	if not data is Dictionary:
		return result
	result.village_name = clean_name(str(data.get("name", "")))
	for part in ["cloth", "trim", "pattern", "emblem"]:
		var value: Variant = data.get(part, 0)
		if value is int or value is float:
			result.set(part, clampi(int(value), 0, 99))
	return result


## One line, not too long, never empty.
static func clean_name(text: String) -> String:
	var clean := text.strip_escapes().strip_edges().left(MAX_NAME_LENGTH).strip_edges()
	return clean if not clean.is_empty() else USUAL_NAME
