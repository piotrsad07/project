class_name RivalryDef
extends Resource
## Craft rivals: two in the same trade who push each other on (see RivalrySystem).

## Chance each day that one new pair of craft rivals forms in the village.
@export_range(0.0, 1.0) var chance_per_day: float = 0.1
## Their levels in the trade's skill differ by at most this much.
@export_range(0, 150) var skill_gap: int = 10
## Work speed of both while both work in the trade.
@export_range(1.0, 2.0) var work_multiplier: float = 1.05
## Chance each day that the rivalry boils over into a feud.
@export_range(0.0, 1.0) var boil_chance_per_day: float = 0.03
## After this many days without a feud it ends in respect (12 days = a year).
@export_range(1, 200) var length_days: int = 12
@export var started_text: String = "{first} and {second} are now craft rivals."
@export var feud_text: String = "The rivalry of {first} and {second} turned into a feud."
@export var respect_text: String = "The rivalry of {first} and {second} ended in respect."
