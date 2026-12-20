class_name TraitDef
extends Resource
## One personality trait a settler can have, e.g. "Strong". Shown as a chip in the settler
## panel. For now traits are labels only: no game rule reads them yet.

## Short unique name used in code and saves, e.g. "strong".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## One line shown when hovering the chip.
@export_multiline var description: String = ""
