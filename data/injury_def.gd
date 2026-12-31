class_name InjuryDef
extends Resource
## A wound that never heals (in data/combat.tres).

## Short unique name used in saves. Never change it.
@export var id: StringName = &""
## Shown in the settler panel.
@export var display_name: String = ""
@export_range(0.1, 1.0) var work_multiplier: float = 1.0
@export_range(0.1, 1.0) var walk_multiplier: float = 1.0
## Damage dealt hand to hand.
@export_range(0.1, 1.0) var damage_multiplier: float = 1.0
## Chance to hit with a bow or crossbow.
@export_range(0.1, 1.0) var aim_multiplier: float = 1.0
