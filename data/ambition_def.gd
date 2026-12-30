class_name AmbitionDef
extends Resource
## One life ambition: the single long dream a settler has (see AmbitionSystem).
## To add one: create a file in data/ambitions/ and list it in data/ambitions.tres.

enum Goal { HOME_BY_WATER, MASTER_CRAFT, FAMILY, CLOSE_FRIENDS, SAVE_UP, MARRY_AWAY, GO_HOME }

@export var id: StringName = &""
## Shown on the settler panel. "{skill}" is replaced for a craft.
@export var display_name: String = ""
@export var goal: Goal = Goal.HOME_BY_WATER
## The chronicle line when it comes true. "{name}" and "{skill}" are replaced.
@export var done_text: String = ""
## HOME_BY_WATER: water this many tiles from any part of the house counts.
@export_range(1, 20) var water_reach: int = 3
## MASTER_CRAFT: the skill level to reach.
@export_range(1, 150) var craft_level: int = 30
## CLOSE_FRIENDS: how many, and the closeness that makes a friend a close one.
@export_range(1, 10) var friends_needed: int = 2
@export_range(1.0, 100.0) var friend_score: float = 20.0
## SAVE_UP, MARRY_AWAY, GO_HOME: happy, fed days before the dream is ready.
@export_range(1, 200) var days_needed: int = 12
## Why they leave once it comes true ("" = the dream keeps them here).
@export var leave_text: String = ""
