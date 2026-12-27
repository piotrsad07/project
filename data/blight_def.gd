class_name BlightDef
extends Resource
## Crop blight: once in a while a field tile falls sick. Farmers cut it out first; a sick tile
## that is still there the next day spreads to neighbours of the same crop and is lost. So mixing
## crops stops it. See FieldService. The one file is data/blight.tres.

## Chance each growing day that an outbreak starts (only while none is going on).
@export_range(0.0, 1.0) var chance_per_day: float = 0.06
## Fewer planted tiles than this in the whole village are never struck.
@export_range(1, 200) var min_planted_tiles: int = 8
## The first year it can strike.
@export_range(1, 20) var first_year: int = 2
## Chance for each neighbour of the same crop to catch it overnight.
@export_range(0.0, 1.0) var spread_chance: float = 0.5
## Seconds a farmer needs to cut out one sick tile.
@export_range(0.1, 60.0) var cut_seconds: float = 3.0
## Colour of sick plants (the field view).
@export var color: Color = Color(0.36, 0.27, 0.2)
