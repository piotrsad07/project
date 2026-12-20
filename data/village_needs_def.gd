class_name VillageNeedsDef
extends Resource
## Numbers for the "Village needs" note (data/village_needs.tres).

## Below this many meals in the storehouses the note says food is running low.
@export var low_food_meals: float = 4.0
## How many game hours a green "finished" line stays.
@export var green_hold_hours: float = 6.0
## The most lines the note shows.
@export var max_lines: int = 3
## Real seconds between two checks of the settlement.
@export var recompute_seconds: float = 0.5
## Building statuses that are normal and never listed.
@export var ignored_statuses: PackedStringArray = ["Waiting for spring"]
