class_name UnlockNodeDef
extends Resource
## One node of an unlock tree (research now, cultures later): what it needs and what it opens.

## Short unique name used in code and saves.
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
@export_multiline var description: String = ""
## Nodes that must be done first.
@export var prerequisites: Array[UnlockNodeDef] = []
## True = all of the prerequisites, false = any one of them.
@export var needs_all: bool = true
## Nodes that close this one for good once they are done (the two cultures).
@export var excludes: Array[StringName] = []

@export_group("Unlocks")
# shortcut: two plain lists; make unlocks their own Resource classes when a third kind appears.
## Buildings (upgrade tiers too) that can't be placed before this is done.
@export var unlocks_buildings: Array[BuildingDef] = []
## Deep deposits this shows on the map (resource ids, e.g. coal).
@export var reveals_materials: Array[StringName] = []
