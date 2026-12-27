class_name CharterRuleDef
extends Resource
## One rule of the village charter (data/charter/*.tres), switched on and off by the player.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Added to the night work speed (longer days).
@export_range(0.0, 1.0) var night_work_bonus: float = 0.0
## Multiplies how fast settlers get hungry.
@export_range(0.1, 3.0) var hunger_multiplier: float = 1.0
## Every this many days nobody works (0 = never).
@export_range(0, 60) var rest_every_days: int = 0
## Burned once a day while the rule is on (empty = costs nothing). The rule does nothing
## while the stores hold none of it.
@export var fuel: ResourceDef
## One unit of fuel a day for every this many settlers (rounded up).
@export_range(1, 50) var settlers_per_fuel: int = 4
