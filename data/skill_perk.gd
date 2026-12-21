class_name SkillPerk
extends Resource
## A one-off reward for reaching a level in a skill, on top of the curve. The perk adds `amount`
## to one stat for good. Perks above level 100 need a passion, because only passions raise the cap.

## Short unique name, e.g. "extra_logs".
@export var id: StringName = &""
## The level that unlocks it.
@export_range(1, 150) var level: int = 50
## One line for the tooltip, e.g. "Sometimes finds an extra log".
@export var description: String = ""
## The stat it improves (one of the names in Stats).
@export var stat: StringName = &""
## Added to the stat's multiplier (0.1 = 10% more).
@export var amount: float = 0.1
