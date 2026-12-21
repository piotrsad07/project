class_name StatChange
extends Resource
## One change a trait makes to a stat (see Stats), e.g. Strong: carry_capacity +0.25.

## Which stat it changes (one of the names in Stats).
@export var stat: StringName = &""
## Added to the stat's multiplier (0.25 = 25% more, -0.2 = 20% less).
@export var amount: float = 0.0
## Only for work or experience in this skill (e.g. "building"). Empty = always.
@export var skill: StringName = &""
