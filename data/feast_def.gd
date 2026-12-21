class_name FeastDef
extends Resource
## The harvest feast (data/feast.tres): when it can be held, what it costs and what it gives.

## The season (SeasonDef.id) in which the feast can be held, once a year.
@export var season_id: StringName = &"autumn"
## Meals of food taken from the stores per settler (one meal fills an empty belly).
@export_range(0.0, 20.0) var meals_per_settler: float = 2.0
## Extra work speed afterwards (0.15 = 15% faster).
@export_range(0.0, 2.0) var work_speed_bonus: float = 0.15
## How many game days the extra work speed lasts.
@export_range(1, 30) var bonus_days: int = 3
