class_name Autosave
extends RefCounted
## The rotating autosave files. No nodes: Main decides when and builds the session.

const DISPLAY_NAME: String = "Autosave"


## The slot of one autosave: number 1 is the newest.
static func slot_name(def: AutosaveDef, number: int) -> String:
	return "%s_%d" % [def.slot_prefix, number]


## Writes a new save as number 1 and moves the older ones down, dropping the oldest.
## The new file is written first, so a failed save leaves the old ones as they were.
static func save(session: GameSession, ctx: SaveContext, def: AutosaveDef,
		display_name: String = DISPLAY_NAME) -> bool:
	if def.keep <= 0:
		return false
	# Not ".json", so the save list never shows a half-finished autosave.
	var pending := "%s/%s.pending" % [SaveSlots.DIR, def.slot_prefix]
	if not SaveLoadService.save_game(session, ctx, pending, display_name):
		return false
	_shift_older(def)
	return DirAccess.rename_absolute(pending, SaveSlots.slot_path(slot_name(def, 1))) == OK


static func _shift_older(def: AutosaveDef) -> void:
	for number in range(def.keep, 1, -1):
		var newer := slot_name(def, number - 1)
		if SaveSlots.exists(newer):
			DirAccess.rename_absolute(SaveSlots.slot_path(newer), SaveSlots.slot_path(slot_name(def, number)))
