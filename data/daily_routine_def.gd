class_name DailyRoutineDef
extends Resource
## When settlers work, spend the evening and sleep (data/daily_routine.tres).
## Work is from `work_start_hour` to `work_end_hour`, then a free evening until
## `sleep_hour`, then night until work starts again. Used by DailyRoutine.

@export_range(0, 23) var work_start_hour: int = 6
@export_range(0, 23) var work_end_hour: int = 20
@export_range(0, 23) var sleep_hour: int = 22
## Work speed boost that makes up for the shorter day (1.0 = none).
@export_range(0.1, 5.0) var day_work_multiplier: float = 1.4
## Hunger lost while asleep, compared with awake (0.5 = half).
@export_range(0.0, 1.0) var sleep_hunger_multiplier: float = 0.5
## Chance that an adult goes to a tavern in the evening (if one has a free seat).
@export_range(0.0, 1.0) var tavern_chance: float = 0.4
## Gardens, pastimes and fire stories (null = off duty is only home and the tavern).
@export var free_time: FreeTimeDef

## A workplace's own hours (SetHoursCommand): how much longer or shorter the day is.
@export_range(0, 6) var long_start_earlier: int = 1
@export_range(0, 6) var long_end_later: int = 2
@export_range(0, 6) var short_start_later: int = 1
@export_range(0, 6) var short_end_earlier: int = 2
## How far an early or late shift moves the whole day, bedtime too.
@export_range(0, 6) var shift_hours: int = 2


## (work starts, work ends, bedtime) for a length (-1 short, 0 normal, 1 long) and a shift
## (-1 early, 0 normal, 1 late). Not wrapped: bedtime 24 is midnight.
func hours_for(length: int, shift: int) -> Vector3i:
	var start := work_start_hour
	var end := work_end_hour
	if length > 0:
		start -= long_start_earlier
		end += long_end_later
	elif length < 0:
		start += short_start_later
		end -= short_end_earlier
	var moved := shift * shift_hours
	return Vector3i(start + moved, end + moved, sleep_hour + moved)
