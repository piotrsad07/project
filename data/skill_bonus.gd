class_name SkillBonus
extends Resource
## One thing a skill improves: a stat (see Stats, e.g. "work_speed") and a curve that gives the
## bonus at each level. The curve's X axis is the skill level (0 to 150), its Y axis is the
## bonus added to the stat's multiplier (0.5 = 50% more). Draw it in the Inspector: steady,
## fast early, or a big jump at level 100, no code needed.

## Which stat it changes (one of the names in Stats).
@export var stat: StringName = &""
## Bonus at each level (X = level 0 to 150, Y = bonus).
@export var curve: Curve


## The bonus at this level (0 with no curve).
func at_level(level: int) -> float:
	return curve.sample(float(level)) if curve != null else 0.0
