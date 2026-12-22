class_name RankDef
extends UnlockNodeDef
## One village rank (data/ranks/*.tres): what the settlement must have to reach it, and what it
## opens (`unlocks_buildings` and `also_opens`). A rank, once reached, is never lost.

@export_group("Asks for")
## Settlers living here (0 = not asked).
@export_range(0, 500) var min_settlers: int = 0
## Every settler has a home.
@export var everyone_housed: bool = false
## Meals in storehouses and piles (0 = not asked).
@export_range(0, 10000) var min_meals: int = 0
## The village's average happiness (0 = not asked).
@export_range(0, 100) var min_happiness: int = 0
## One finished building of each of these.
@export var needs_buildings: Array[BuildingDef] = []

@export_group("Unlocks")
## Things that are not buildings, by name, for the Village scroll (e.g. the Charter).
@export var also_opens: PackedStringArray = []
