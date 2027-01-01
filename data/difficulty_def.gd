class_name DifficultyDef
extends Resource
## How hard a village is. Picked with New game, kept in its save. All 1 (and 0 extra raiders)
## is the usual game.

@export var id: StringName = &"normal"
@export var display_name: String = "Normal"
@export var description: String = ""
## Times the daily chance of a raid. 0 = nobody ever raids.
@export_range(0.0, 10.0) var raid_chance: float = 1.0
## Raiders added to every raid.
@export_range(0, 20) var extra_raiders: int = 0
## Times how fast settlers get hungry.
@export_range(0.1, 5.0) var hunger: float = 1.0
## Times the goods in the starting pile.
@export_range(0.0, 10.0) var starting_goods: float = 1.0
