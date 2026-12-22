class_name CandleDef
extends Resource
## Candles (data/candles.tres): in the dark seasons every lived-in house burns them, and the
## people living there are happier for it (HappinessDef.candle_points).

## The good a house burns.
@export var resource: ResourceDef
## Game days one candle lasts.
@export_range(1, 100) var days_per_candle: int = 2
## Seasons in which houses light candles (compared by id). Empty = all year.
@export var lit_in: Array[SeasonDef] = []


## True if houses light candles in this season (null = no seasons = yes).
func is_lit_in(season: SeasonDef) -> bool:
	if season == null or lit_in.is_empty():
		return true
	return lit_in.any(func(entry: SeasonDef) -> bool: return entry.id == season.id)
