class_name HeroDef
extends Resource
## One kind of hero: a special person who never does village jobs. Advisors work in the Great
## Banner Hall and change one village stat; a leader helps settlers fighting near them.

@export var id: StringName = &""
@export var title: String = ""
## Shown when they wait at a door.
@export_multiline var description: String = ""
## True: comes only once the Great Banner Hall stands, and walks there to work.
@export var is_advisor: bool = false
## True: comes only while a finished barracks has no leader yet, and waits there. Else one of a kind.
@export var stationed: bool = false
## Advisors: the village stat they change (see VillageEffects) and by how much.
@export var stat: StringName = &""
@export var amount: float = 0.0
## Leaders: settlers fighting within this many tiles get these (0 = not a leader).
@export_range(0, 30) var lead_radius: int = 0
@export var morale_bonus: int = 0
@export_range(0.0, 0.5) var hit_bonus: float = 0.0
@export_range(16, 80) var min_age: int = 28
@export_range(16, 80) var max_age: int = 45
## Skill id -> level they arrive with.
@export var skill_levels: Dictionary[StringName, int] = {}
## What they bring with them (null = nothing).
@export var weapon: ResourceDef
