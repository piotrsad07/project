class_name WorkerSkills
extends RefCounted
## One worker's experience in each skill (SkillDef), in seconds of work. The level and the
## speed bonus come from the SkillDef, so the numbers live in /data. Saved with the worker.

## A skill reached a new level.
signal level_up(skill: SkillDef, level: int)

## Experience per skill id, in seconds of work.
var xp: Dictionary[StringName, float] = {}


## Adds `seconds` of work to the skill. Sends level_up when that reaches a new level.
func add_xp(skill: SkillDef, seconds: float) -> void:
	if skill == null or seconds <= 0.0:
		return
	var before := level(skill)
	xp[skill.id] = xp_of(skill) + seconds
	var after := level(skill)
	if after > before:
		level_up.emit(skill, after)


## Experience in this skill (0 if never trained).
func xp_of(skill: SkillDef) -> float:
	return xp.get(skill.id, 0.0) if skill != null else 0.0


## Current level in this skill (0 if none).
func level(skill: SkillDef) -> int:
	return skill.level_for(xp_of(skill)) if skill != null else 0


## Work speed from this skill (1.0 with no skill).
func speed_multiplier(skill: SkillDef) -> float:
	return skill.speed_at(level(skill)) if skill != null else 1.0


## How far into the current level, 0.0 to 1.0 (1.0 at the top level).
func level_progress(skill: SkillDef) -> float:
	if skill == null:
		return 0.0
	if level(skill) >= skill.max_level:
		return 1.0
	return fmod(xp_of(skill), skill.xp_per_level) / skill.xp_per_level


## For saving: {skill id: experience}.
func to_dictionary() -> Dictionary:
	var result: Dictionary = {}
	for skill_id in xp:
		result[String(skill_id)] = xp[skill_id]
	return result


## Loads what to_dictionary wrote (unknown or bad values are skipped).
func load_dictionary(data: Dictionary) -> void:
	xp.clear()
	for key in data:
		var value: Variant = data[key]
		if value is float or value is int:
			xp[StringName(str(key))] = maxf(float(value), 0.0)
