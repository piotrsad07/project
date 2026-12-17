class_name ProfessionDef
extends Resource
## A job a worker can have, e.g. woodcutter. Workers without a workplace use their unit's
## default profession (hauler/builder): they carry goods and build construction sites.
## A building with worker slots names the profession its workers take on (`required_profession`).

## Short unique name used in code and saves, e.g. "woodcutter".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
