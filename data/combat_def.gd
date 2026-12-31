class_name CombatDef
extends Resource
## Health, injuries, bleeding and the dummy raider (data/combat.tres).

@export var max_health: int = 100
## Below this a settler is injured: slower at work and on foot.
@export var injured_below: int = 60
@export_range(0.1, 1.0) var injured_work_multiplier: float = 0.75
@export_range(0.1, 1.0) var injured_walk_multiplier: float = 0.8
## Nothing can push health lower than this yet (0 once battles can kill).
@export var min_health: int = 1
## Healed per game day, and the extra a healer's care (one remedy) adds.
@export var heal_per_day: int = 10
@export var healer_heal_per_day: int = 20

@export_group("Bleeding")
@export_range(0.0, 1.0) var bleed_chance: float = 0.3
@export var bleed_per_hour: int = 3
## Game hours until a wound closes by itself (0 = only a healer can stop it).
@export var bleed_stops_after_hours: int = 8

@export_group("Dummy raider")
## Seconds of game time between two swings.
@export var hit_every_seconds: float = 2.0
@export_range(0.0, 1.0) var hit_chance: float = 0.6
@export var damage_min: int = 10
@export var damage_max: int = 20
## How many tiles away the raider reaches (diagonals count as one).
@export var reach_tiles: int = 1
