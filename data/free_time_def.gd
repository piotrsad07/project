class_name FreeTimeDef
extends Resource
## What settlers do when they are off work: kitchen gardens, pastimes and stories by the fire
## (data/free_time.tres). Used by FreeTime.

@export_group("Pastimes")
## Chance that a grown-up who did not go to the tavern gardens or does a pastime in the evening.
@export_range(0.0, 1.0) var pastime_chance: float = 0.5
## Happiness from a pastime (lasts HappinessDef.moment_hours, never stacks).
@export_range(0, 50) var pastime_happiness: int = 3
## Settlers fish for fun at water this many tiles away or closer.
@export_range(0, 40) var fishing_reach: int = 12

@export_group("Kitchen gardens")
## Evenings (or rest days) of tending a garden needs before it gives food.
@export_range(1, 20) var garden_tends_needed: int = 4
## Chance that someone with a garden that still needs tending goes to it.
@export_range(0.0, 1.0) var garden_chance: float = 0.5
@export var garden_yield: ResourceDef
@export_range(0, 50) var garden_yield_amount: int = 4
## The season in which gardens give their food, once a year.
@export var harvest_season_id: StringName = &"autumn"

@export_group("Stories by the fire")
@export var story_season_id: StringName = &"winter"
@export_range(1, 20) var story_listeners: int = 5
## Chance that a child catches a passion from one story (at most once in a childhood).
@export_range(0.0, 1.0) var story_passion_chance: float = 0.05
@export var story_passion: PassionDef
## {name} is the child, {teller} the one who told the tale, {skill} the new passion.
@export var story_text: String = "{name} heard {teller}'s tale by the fire and took to {skill}."
