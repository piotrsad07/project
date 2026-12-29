class_name ClothingDef
extends Resource
## Warm clothes (data/clothing.tres). Adults take a set from the storehouses and piles by
## themselves and wear it out day by day, whatever job they hold. A set only helps: more
## happiness (HappinessDef.clothes_points) and less slowdown in a cold house
## (WarmthDef.clothed_cold_work_multiplier).

## What one set is, as goods in the storehouse.
@export var resource: ResourceDef
## Days one set lasts (a year is 12 days).
@export_range(1, 100) var wear_days: int = 12
## The better set a skilled tailor makes (empty = none). Taken before a plain one.
@export var fine_resource: ResourceDef
## Days one fine set lasts.
@export_range(1, 100) var fine_wear_days: int = 24
