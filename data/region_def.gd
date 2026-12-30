class_name RegionDef
extends Resource
## The numbers of the world around the village (see RegionSystem). data/region.tres.

@export_group("Neighbours")
@export var village_names: PackedStringArray
@export var family_names: PackedStringArray
@export_range(0, 8) var village_count: int = 4
## How many world cells away a neighbour may be.
@export_range(1, 4) var min_distance: int = 2
@export_range(1, 4) var max_distance: int = 3
@export_range(1, 200) var people_min: int = 10
@export_range(1, 200) var people_max: int = 30
## The villages move on every this many days (a season).
@export_range(1, 24) var step_days: int = 3
## Goods villages want, sell and run short of (resource ids).
@export var goods: Array[StringName] = []
@export_range(0.0, 1.0) var shortage_chance: float = 0.25
## How many steps a shortage lasts.
@export_range(1, 12) var shortage_steps: int = 2
@export_range(1, 500) var news_kept: int = 100

@export_group("Traders and travellers")
@export var trader_names: PackedStringArray
@export_range(1, 6) var trader_count: int = 3
## A trader stops for this much silver even if you have no spare goods they want.
@export_range(0, 1000) var trader_min_silver: int = 10
## Chance per day that somebody walks across the map.
@export_range(0.0, 1.0) var traveller_chance: float = 0.35

@export_group("Newcomers and leaving")
## Chance that a welcomed stranger came from a neighbour (and may one day go home).
@export_range(0.0, 1.0) var from_neighbour_chance: float = 0.35
## Below this happiness a day counts as miserable.
@export_range(0, 100) var leave_happiness: int = 35
## Miserable days in a row before a settler leaves.
@export_range(1, 60) var leave_days: int = 8
## Nobody leaves before this day.
@export_range(0, 200) var leave_from_day: int = 12
## Chance per day that someone whose dream is to leave goes, once it is ready.
@export_range(0.0, 1.0) var dream_leave_chance: float = 0.2

@export_group("Rival hamlet")
@export_range(1, 500) var hamlet_from_day: int = 13
## Chance per season, from that day, that the family arrives.
@export_range(0.0, 1.0) var hamlet_chance: float = 0.3
@export_range(2, 20) var claim_radius: int = 6
## The claim is at least this far from the middle of the start cell, in tiles.
@export_range(0, 200) var claim_keep_clear: int = 20

@export_group("Bandits")
## Chance per season that bandits rob a neighbour.
@export_range(0.0, 1.0) var raid_chance: float = 0.25
## Days a trader stays away from a robbed road.
@export_range(0, 60) var raid_delay_days: int = 6
