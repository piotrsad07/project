class_name WarmthDef
extends Resource
## Winter warmth (data/warmth.tres). Which seasons need fuel is SeasonDef.needs_heating, how much
## a house burns is BuildingDef.heat_per_day, what burns is ResourceDef.heat_value.

## Work speed of a settler who is cold (their house has no fuel, or they have no home).
@export_range(0.1, 1.0) var cold_work_multiplier: float = 0.7
## Work speed of a cold settler who wears warm clothes.
@export_range(0.1, 1.0) var clothed_cold_work_multiplier: float = 0.85
## Walking speed of a cold settler.
@export_range(0.1, 1.0) var cold_walk_multiplier: float = 0.85
## Shown above a house that could not get fuel today.
@export var cold_status: String = "No firewood"
