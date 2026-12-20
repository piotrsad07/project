class_name SkillDef
extends Resource
## One skill a worker gets better at by doing the work, e.g. woodcutting. Each skill belongs to
## one profession: while a worker of that profession does timed work (chopping, planting,
## picking, field work, building), every second of work adds one point of experience, and each
## level makes that work a little faster. Walking is never affected.

## Short unique name used in code and saves, e.g. "woodcutting".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## The profession whose work trains this skill (and gets the speed bonus).
@export var profession: ProfessionDef
## Seconds of work needed for each level (level = experience / this, up to max_level).
@export_range(1.0, 3600.0) var xp_per_level: float = 60.0
## The highest level a worker can reach.
@export_range(0, 50) var max_level: int = 10
## How much faster each level makes the work, e.g. 0.05 = 5% faster per level.
@export_range(0.0, 1.0) var speed_bonus_per_level: float = 0.05


## The level reached with this much experience (0 to max_level).
func level_for(xp: float) -> int:
	return clampi(floori(xp / xp_per_level), 0, max_level)


## Work speed at this level: 1.0 at level 0, plus speed_bonus_per_level per level.
func speed_at(level: int) -> float:
	return 1.0 + speed_bonus_per_level * clampi(level, 0, max_level)
