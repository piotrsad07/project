class_name TraitDef
extends Resource
## One personality trait a settler can have, e.g. "Strong". Shown as a chip in the settler
## panel. It changes stats (`changes`) and can stop a settler from doing some jobs.

## Short unique name used in code and saves, e.g. "strong".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## One line shown when hovering the chip.
@export_multiline var description: String = ""
## The stats this trait changes (carry capacity, work speed, experience rate...).
@export var changes: Array[StatChange] = []
## A trait (by id) nobody can have together with this one.
@export var opposite: StringName = &""
## Professions a settler with this trait refuses to do (empty = none).
@export var blocked_professions: Array[ProfessionDef] = []
