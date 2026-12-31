class_name QualityTierDef
extends Resource
## One quality above plain (data/quality.tres). Its chance per crafter level and what it does.

## Short unique name used in saves. Never change it once players have saves; the name can change.
@export var id: StringName = &""
## Name shown to the player, put before the good: "Fine" tools.
@export var display_name: String = ""
## Percent chance at each of QualityDef.levels (in between slides smoothly).
@export var chances: PackedFloat32Array = []
## Days a tool or set of clothes lasts, times the plain one.
@export_range(1.0, 10.0) var days_multiplier: float = 1.0
## Silver value, times the plain one.
@export_range(1.0, 20.0) var price_multiplier: float = 1.0
## Work speed with a tool of this quality.
@export_range(1.0, 3.0) var work_multiplier: float = 1.0


## Damage (weapons) or block chance (shields) in a fight.
@export_range(1.0, 3.0) var combat_multiplier: float = 1.0


## Percent chance for a crafter of this level.
func chance_at(level: int, levels: PackedInt32Array) -> float:
	var last := mini(levels.size(), chances.size()) - 1
	if last < 0:
		return 0.0
	for i in last:
		if level < levels[i + 1]:
			var part := clampf(float(level - levels[i]) / (levels[i + 1] - levels[i]), 0.0, 1.0)
			return lerpf(chances[i], chances[i + 1], part)
	return chances[last]
