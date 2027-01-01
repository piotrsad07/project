class_name RaidDef
extends Resource
## Raids on the village (data/raids.tres). How raiders fight and loot is in CombatDef.

## No raid before this day.
@export_range(1, 500) var from_day: int = 20
## At least this many days between two raids (a season is 3 days).
@export_range(1, 200) var gap_days: int = 6
## Chance per day for a rich village (0 = no raids).
@export_range(0.0, 1.0) var chance: float = 0.06
## Silver worth of goods and coin: below the first nobody comes, the second counts as rich.
@export_range(0, 100000) var min_wealth: int = 150
@export_range(1, 100000) var rich_wealth: int = 600
## No raid on a village with fewer grown-ups than this.
@export_range(1, 100) var min_adults: int = 5
## The raid is not sized to the village's defences.
@export_range(1, 50) var size_min: int = 3
@export_range(1, 50) var size_max: int = 5
## Picked from at random for each raider (list one twice to make it likelier).
@export var kinds: Array[EnemyDef] = []
## Who sends them when nobody else is named.
@export var origin: String = "the hills"
## Game hours between the sighting and the raiders reaching the map.
@export_range(0, 48) var warning_hours: int = 4
## Added when a guard is standing at a watchtower.
@export var guard_watch_hours: int = 4
## Added to it when a watchtower stands.
@export_range(0, 48) var watch_hours: int = 4
## Silver worth one raider carries off.
@export_range(1, 1000) var loot_per_raider: int = 30
## How often a raid on a village with animals sends every second raider to a pen.
@export_range(0.0, 1.0) var pen_raid_chance: float = 0.5
