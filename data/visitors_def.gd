class_name VisitorsDef
extends Resource
## The numbers of the people and things that come from outside (data/visitors.tres): inn guests,
## travelling players, map pieces, the old road and dyes.

@export_group("Inn")
## Chance each day that travellers stay (there must be a finished inn).
@export_range(0.0, 1.0) var guest_chance: float = 0.5
## Food value one guest eats.
@export_range(0.0, 20.0) var guest_food_value: float = 2.0
## Silver one guest pays.
@export_range(0, 100) var guest_silver: int = 3
## Food value per settler that visitors never touch.
@export_range(0.0, 20.0) var food_kept_per_settler: float = 4.0

@export_group("Travelling players")
@export_range(0.0, 1.0) var players_chance: float = 0.06
@export_range(0, 200) var players_min_settlers: int = 6
## Days before players come again.
@export_range(1, 200) var players_gap_days: int = 10
## Food value they eat.
@export_range(0.0, 100.0) var players_food_value: float = 8.0
@export_range(0, 50) var players_points: int = 6
## Extra points when the village has a bard's stage.
@export_range(0, 50) var players_stage_points: int = 4
@export_range(1.0, 480.0) var players_hours: float = 72.0
## One of these is told when they arrive.
@export var news: PackedStringArray = []

@export_group("Map pieces")
## Chance on a market day that the merchant has a piece.
@export_range(0.0, 1.0) var piece_chance: float = 0.35
@export_range(0, 1000) var piece_silver: int = 15
@export_range(1, 10) var pieces_needed: int = 3
## How far (tiles) from the middle of the map the cache is.
@export_range(1, 200) var cache_min_distance: int = 12
@export_range(1, 200) var cache_max_distance: int = 30
@export var cache_loot: Dictionary[ResourceDef, int] = {}
@export_range(0, 1000) var cache_silver: int = 40

@export_group("Old road")
## The broken road laid on a new map (none = no old road).
@export var broken_road: RoadDef
## The road that restores it.
@export var restored_road: RoadDef
## Rows below the middle of the map it runs along.
@export_range(-50, 50) var road_row_offset: int = 9
## It ends this many tiles short of the middle.
@export_range(0, 100) var road_end_gap: int = 6
## Extra inn guests and merchant silver once it is whole again.
@export_range(0, 20) var road_guests: int = 2
@export_range(0, 1000) var road_silver: int = 30

@export_group("Dyes")
@export var dye: ResourceDef
## Happiness from dyed warm clothes, and from a painted door.
@export_range(0, 50) var clothes_points: int = 3
@export_range(0, 50) var door_points: int = 3
@export var door_colors: Array[Color] = []
