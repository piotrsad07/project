class_name WorkerSkills
extends RefCounted
## One worker's experience in each skill (SkillDef), in seconds of training, and its passions.
## The level comes from the SkillDef (experience per level) and the passion (level cap and
## experience speed), so the numbers live in /data. Saved with the worker.

## A skill reached a new level.
signal level_up(skill: SkillDef, level: int)

## The cap used when no passion data is set (a plain worker with no passion).
const FALLBACK_CAP := 100

## Experience per skill id, in seconds of training.
var xp: Dictionary[StringName, float] = {}
## The passion this worker has for some skills (skill id -> PassionDef).
var passions: Dictionary[StringName, PassionDef] = {}
## What every skill without a passion has (the "none" passion; null = FALLBACK_CAP, 1x).
var base_passion: PassionDef
## Skills trained since the last fade() call (they do not fade this hour).
var _trained: Dictionary[StringName, bool] = {}


## The passion for this skill (the base passion if none was rolled).
func passion_of(skill: SkillDef) -> PassionDef:
	return passions.get(skill.id, base_passion) if skill != null else null


## The passion for this skill if one was rolled, null for a skill without a passion.
func special_passion(skill: SkillDef) -> PassionDef:
	var passion := passion_of(skill)
	return passion if passion != base_passion else null


## The highest level reachable in this skill.
func cap(skill: SkillDef) -> int:
	var passion := passion_of(skill)
	return passion.level_cap if passion != null else FALLBACK_CAP


## Adds `seconds` of training to the skill, times the passion's xp_multiplier and `rate` (trait
## and skill bonuses). Sends level_up when that reaches a new level. At the cap nothing is gained.
func add_xp(skill: SkillDef, seconds: float, rate: float = 1.0) -> void:
	if skill == null or seconds <= 0.0 or rate <= 0.0:
		return
	_trained[skill.id] = true
	var before := level(skill)
	if before >= cap(skill):
		return
	var passion := passion_of(skill)
	var gained := seconds * rate * (passion.xp_multiplier if passion != null else 1.0)
	xp[skill.id] = xp_of(skill) + gained
	var after := level(skill)
	if after > before:
		level_up.emit(skill, after)


## Experience in this skill (0 if never trained).
func xp_of(skill: SkillDef) -> float:
	return xp.get(skill.id, 0.0) if skill != null else 0.0


## Current level in this skill (0 if none).
func level(skill: SkillDef) -> int:
	return skill.level_for(xp_of(skill), cap(skill)) if skill != null else 0


## How far into the current level, 0.0 to 1.0 (1.0 at the cap).
func level_progress(skill: SkillDef) -> float:
	if skill == null:
		return 0.0
	if level(skill) >= cap(skill):
		return 1.0
	return fmod(xp_of(skill), skill.xp_per_level) / skill.xp_per_level


## Skills that were not trained since the last call lose `skill.fade_per_hour` experience per
## game hour, down to 0 (levels can drop). Call it with the game hours that passed.
func fade(skills: Array[SkillDef], hours: float) -> void:
	if hours > 0.0:
		for skill in skills:
			if skill.fade_per_hour > 0.0 and not _trained.has(skill.id) and xp.has(skill.id):
				xp[skill.id] = maxf(xp[skill.id] - skill.fade_per_hour * hours, 0.0)
	_trained.clear()


## For saving: {skill id: experience}.
func to_dictionary() -> Dictionary:
	var result: Dictionary = {}
	for skill_id in xp:
		result[String(skill_id)] = xp[skill_id]
	return result


## For saving: {skill id: passion id}.
func passions_to_dictionary() -> Dictionary:
	var result: Dictionary = {}
	for skill_id in passions:
		result[String(skill_id)] = String(passions[skill_id].id)
	return result


## Loads what to_dictionary wrote (unknown or bad values are skipped).
func load_dictionary(data: Dictionary) -> void:
	xp.clear()
	for key in data:
		var value: Variant = data[key]
		if value is float or value is int:
			xp[StringName(str(key))] = maxf(float(value), 0.0)


## Loads what passions_to_dictionary wrote, looking the ids up in `catalog` (unknown ids are skipped).
func load_passions(data: Dictionary, catalog: PassionCatalog) -> void:
	passions.clear()
	if catalog == null:
		return
	for key in data:
		var found := catalog.find(StringName(str(data[key])))
		if found != null:
			passions[StringName(str(key))] = found
