class_name CaravanDef
extends Resource
## The numbers of outposts and caravans (see CaravanSystem). data/caravans.tres.

@export_group("Outposts")
@export var kinds: Array[OutpostDef] = []
## How many world cells from home an outpost spot may lie.
@export_range(1, 3) var max_distance: int = 3
@export_range(1, 12) var workers_max: int = 4
## Days of travel for each world cell of distance.
@export_range(1, 10) var days_per_cell: int = 1
## A loaded caravan sets off on every day that divides by this.
@export_range(1, 30) var every_days: int = 3
@export_range(0.0, 5.0) var food_per_head_day: float = 1.0
## Health an outpost worker wins back each day.
@export_range(0, 100) var heal_per_day: int = 5
@export_group("Ambushes")
## Only while there is a bandit camp.
@export_range(0.0, 1.0) var ambush_chance: float = 0.2
## Chance per day that bandits attack an outpost itself.
@export_range(0.0, 1.0) var outpost_raid_chance: float = 0.03
@export_range(1, 20) var ambushers_min: int = 2
@export_range(1, 20) var ambushers_max: int = 4
@export_group("Trade with villages")
@export_range(1, 12) var traders_max: int = 3
## The village pays this share of a good's silver value and asks the other.
@export_range(0.0, 2.0) var sell_share: float = 0.9
@export_range(0.0, 5.0) var buy_share: float = 1.15
## Paid on top for a good the village wants.
@export_range(1.0, 3.0) var wanted_bonus: float = 1.25
## Prices get this much better (or worse) for each point of opinion.
@export_range(0.0, 0.2) var opinion_step: float = 0.05
## Silver the village can pay, for each of its people.
@export_range(1, 100) var silver_per_person: int = 8
## How much of each good it sells the village has.
@export_range(1, 200) var village_stock: int = 20
## A good deal raises their opinion at most once in this many days.
@export_range(1, 30) var opinion_gap_days: int = 3
@export_group("Neighbour caravans")
## Chance per day that a village sends a caravan to another.
@export_range(0.0, 1.0) var their_chance: float = 0.25
## How many of theirs may be on the road at once.
@export_range(0, 8) var their_most: int = 2
@export_range(1, 100) var load_min: int = 8
@export_range(1, 100) var load_max: int = 20
@export_range(0, 20) var silver_per_head_carried: int = 2
## One guard for this many people in the village, within the limits.
@export_range(1, 50) var people_per_guard: int = 8
@export_range(1, 20) var guards_min: int = 2
@export_range(1, 20) var guards_max: int = 6
@export_range(1, 12) var raiders_max: int = 4
@export_group("Escorting a family")
## From this day a family may ask for an escort, with this chance per day.
@export_range(1, 1000) var escort_from: int = 15
@export_range(0.0, 1.0) var escort_chance: float = 0.06
## Days they wait before giving up.
@export_range(1, 30) var escort_wait_days: int = 5
@export_range(1, 12) var escorts_max: int = 4
## Chance of an ambush on the way home.
@export_range(0.0, 1.0) var escort_ambush_chance: float = 0.5
## Age of the child they bring.
@export_range(0, 15) var escort_child_age: int = 8
