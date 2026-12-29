class_name VillageNeedsDef
extends Resource
## Numbers for the "Village needs" note (data/village_needs.tres).

## Below this many meals in the storehouses the note says food is running low.
@export var low_food_meals: float = 4.0
## How many game hours a green "finished" line stays.
@export var green_hold_hours: float = 6.0
## The most lines the note shows.
@export var max_lines: int = 3
## Game hours a need stays hidden after the player right-clicks it away (fires can't be).
@export_range(1.0, 240.0) var dismiss_hours: float = 24.0
## Real seconds between two checks of the settlement.
@export var recompute_seconds: float = 0.5
## Game hours a workshop or site must wait for a good, while somebody makes it, before the
## maker is named as too slow or short of workers.
@export var slow_after_hours: float = 24.0
## Shown for goods waiting somewhere that every storehouse has switched off (%s = the good).
@export var no_store_text: String = "No storehouse takes %s"
## A good nobody can use as it is -> the line shown while somebody makes it and nobody works
## where it is used (flour: a mill has a miller, but no bakery has a baker).
@export var unused_goods_text: Dictionary[ResourceDef, String] = {}
## Building statuses that are normal and never listed.
@export var ignored_statuses: PackedStringArray = ["Waiting for spring"]
## The wood line of the season report's year chart.
@export var chart_wood: ResourceDef
## How often a game day the year chart notes food, wood and people.
@export_range(1, 24) var chart_samples_per_day: int = 4
## How many game days the year chart goes back.
@export_range(1, 100) var chart_days: int = 12
