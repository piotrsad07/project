class_name SkillCatalog
extends Resource
## The list of every worker skill (woodcutting, farming...). A UnitDef points to it (`skills`).
## To add one: create a SkillDef file in data/skills/, then add it to this list. No code changes.

@export var skills: Array[SkillDef] = []

## Stat id -> the skills with a bonus or perk for it. Stats are asked for on every step, for
## every settler.
var _affecting: Dictionary[StringName, Array] = {}
## Profession -> the skill its work trains.
var _by_profession: Dictionary[ProfessionDef, SkillDef] = {}


## The skills with a bonus or perk for this stat, in list order.
func affecting(stat: StringName) -> Array:
	if not _affecting.has(stat):
		_affecting[stat] = skills.filter(func(skill: SkillDef) -> bool: return skill.affects(stat))
	return _affecting[stat]


## Finds a skill by its id, or null if there is none.
func find(skill_id: StringName) -> SkillDef:
	for skill in skills:
		if skill.id == skill_id:
			return skill
	return null


## The skill trained by this profession's work, or null if it has none.
func for_profession(profession: ProfessionDef) -> SkillDef:
	if profession == null:
		return null
	if not _by_profession.has(profession):
		var found: SkillDef = null
		for skill in skills:
			if skill.is_trained_by(profession):
				found = skill
				break
		_by_profession[profession] = found
	return _by_profession[profession]
