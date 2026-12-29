class_name BuildCategoryDef
extends Resource
## One tab of the build menu (e.g. Housing). Buildings name their tab with BuildingDef.build_category.

## What the tab holds.
enum Kind { BUILDINGS, ROADS, DEMOLISH, CLEAR, UPGRADE, LAYOUTS }

## Short unique name used in code, e.g. "housing".
@export var id: StringName = &""
## Name shown on the tab.
@export var display_name: String = ""
## BUILDINGS = the buildings that name this tab, ROADS = the roads, DEMOLISH = the demolish card, CLEAR = the clear land card, UPGRADE = the upgrade card, LAYOUTS = the saved layouts.
@export var kind: Kind = Kind.BUILDINGS
## Text shown in the details of the Demolish or Clear land card.
@export_multiline var description: String = ""
## Line shown where a building card shows its cost (Demolish and Clear land cards), e.g. "Half the cost back".
@export var card_note: String = ""
