class_name QuarrelDef
extends Resource
## Quarrels brought to the player (see QuarrelSystem): two grown-ups in a feud ask for a judgement.

## Days from one quarrel to the next at the earliest.
@export_range(1, 60) var every_days: int = 6
## Days before the same two bring a quarrel again.
@export_range(1, 200) var pair_days: int = 12
## Days they wait for an answer.
@export_range(1, 30) var wait_days: int = 2
@export var winner_points: int = 5
@export var winner_days: int = 3
@export var loser_points: int = -8
@export var loser_days: int = 6
## Their closeness after a judgement: just short of a feud.
@export_range(-100.0, 0.0) var closeness_after: float = -5.0
@export var won_text: String = "Won the quarrel with {other}"
@export var lost_text: String = "Lost the quarrel with {other}"
@export var judged_text: String = "You sided with {winner} in a quarrel with {loser}."
@export var lapsed_text: String = "{first} and {second} were left to their quarrel."
