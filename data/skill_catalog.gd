class_name SkillCatalog
extends Resource
## The list of every worker skill (woodcutting, farming...). A UnitDef points to it (`skills`).
## To add one: create a SkillDef file in data/skills/, then add it to this list. No code changes.

@export var skills: Array[SkillDef] = []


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
	for skill in skills:
		if skill.is_trained_by(profession):
			return skill
	return null
