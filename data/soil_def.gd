class_name SoilDef
extends Resource
## Tired soil. Each field tile counts how tired it is of one crop: a harvest of that crop adds a
## step, while a harvest of another crop, a day of rest and each winter take one away. A tired
## tile gives less of the crop it is tired of. See FieldService. The one file is data/soil.tres.

## The most steps of tiredness a tile can have.
@export_range(1, 20) var max_tiredness: int = 3
## From this many steps the tile is tired, so the next harvest of that crop is smaller.
@export_range(1, 20) var tired_from: int = 2
## Units a tired tile gives less.
@export_range(0, 50) var tired_penalty: int = 1
## The least a harvest gives, however tired the tile is.
@export_range(1, 50) var min_yield: int = 1
## Steps a resting tile loses for each day of a growing season.
@export_range(0, 20) var rest_day_recovery: int = 1
## Steps every tile loses when winter begins.
@export_range(0, 20) var winter_recovery: int = 1
## What a farmer spreads while plowing a tired tile, if the village has any.
@export var manure: ResourceDef
## Steps of tiredness one load of it takes off.
@export_range(1, 20) var manure_recovery: int = 2
