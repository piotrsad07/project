class_name RoadWordDef
extends Resource
## Word about how the village treats strangers (see RoadWord). The score runs from -limit to
## +limit and changes who comes to the gate.

@export_range(1, 20) var limit: int = 5
## Points for welcoming someone.
@export_range(0, 5) var welcome_points: int = 1
## Points lost for turning someone away, or letting them give up waiting.
@export_range(0, 5) var refusal_points: int = 1
## Every this many days without news the score moves one step back to zero.
@export_range(1, 60) var fade_days: int = 6
## Each point changes the daily chance of a stranger by this share.
@export_range(0.0, 0.2) var chance_per_point: float = 0.04
## From this score on a stranger may bring one extra passion.
@export_range(1, 20) var good_from: int = 3
## From this score down a stranger may bring one passion fewer.
@export_range(-20, -1) var bad_from: int = -3
@export_range(0.0, 1.0) var passion_chance: float = 0.15
