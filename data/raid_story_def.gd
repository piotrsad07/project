class_name RaidStoryDef
extends Resource
## Numbers and songs for what a raid leaves behind (see RaidStory).

@export_group("Marks")
## Days until a scorched patch or a grave cross has faded away.
@export var mark_days: int = 12
@export_group("The bard")
## Days the song of a beaten raid cheers the village.
@export var song_days: int = 4
@export var song_points: int = 5
@export var win_songs: PackedStringArray = []
@export var loss_songs: PackedStringArray = []
@export_group("Parley")
## Bandits ask this much silver for each raider.
@export var price_per_raider: int = 40
## Each time they are paid they ask this much more (0.5 = +50%).
@export var price_growth: float = 0.5
@export_group("Captives")
@export var ransom: int = 80
## A captive nobody pays for comes home after this many days.
@export var captive_days: int = 8
## A captive comes home with this much health.
@export var return_health: int = 40
@export_group("Honours")
@export var trophy_points: int = 2
@export var trophy_max_points: int = 6
