class_name MasterDef
extends Resource
## The wandering master who stays a season and teaches (see MasterSystem).

## Chance when a season starts (at most one master a year).
@export_range(0.0, 1.0) var chance_per_season: float = 0.3
## No master before this year.
@export_range(1, 20) var first_year: int = 2
@export_range(1, 30) var stay_days: int = 3
## Experience speed in the taught skill, for everyone, while the master stays.
@export_range(1.0, 5.0) var xp_multiplier: float = 1.5
## Food the master eats from the stores each day, in food value (bread = 3).
@export_range(0.0, 50.0) var food_value_per_day: float = 5.0
## Game days the question waits; with no answer the master moves on.
@export_range(1, 10) var ask_days: int = 2
@export var came_text: String = "A wandering master came to teach {skill}."
@export var left_text: String = "The wandering master moved on."
@export var hungry_text: String = "There was no food for the wandering master, who moved on."
