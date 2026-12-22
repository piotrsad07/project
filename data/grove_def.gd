class_name GroveDef
extends Resource
## Numbers for the sacred grove (data/grove.tres). GameRulesDef.grove points at it; without one
## a new game gets no grove.

@export_group("Where it grows")
## The middle of the grove lies between these two distances from the middle of the map (tiles).
@export_range(6, 40) var distance_min: int = 12
@export_range(6, 40) var distance_max: int = 18

@export_group("Reward")
## Happiness for every settler while the grove is at peace.
@export var peace_points: int = 8
## Happiness once it has stood at peace for `mature_days`.
@export var mature_points: int = 12
## Days at peace (not counting disturbed days) until the grove is old friends with the village.
@export_range(1, 200) var mature_days: int = 12
## Once mature, the sick get one extra day of healing every this many days (4 = 25% faster).
@export_range(1, 60) var extra_heal_every_days: int = 4

@export_group("Quiet and felling")
## A building, field or road this close (tiles) to a grove tree pauses the reward.
@export_range(0, 10) var quiet_radius: int = 3
## How many times the usual wood a grove tree gives.
@export_range(1.0, 10.0) var wood_multiplier: float = 3.0
## Happiness after a grove tree was felled, and for how many days.
@export var felled_points: int = -15
@export_range(0, 200) var felled_days: int = 12
