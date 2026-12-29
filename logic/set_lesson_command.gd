class_name SetLessonCommand
extends Command
## "Teach this skill at this school": one of the school's job skills.

var building: PlacedBuilding
var skill: SkillDef


func _init(school: PlacedBuilding, picked: SkillDef) -> void:
	building = school
	skill = picked


func is_valid(state: GameState) -> bool:
	return building != null and state.buildings.has(building) and not building.is_under_construction() \
			and building.type.lesson_skills != null and skill != null \
			and skill.category == SkillDef.Category.JOB and building.type.lesson_skills.skills.has(skill) \
			and building.lesson != skill


func apply(_state: GameState) -> void:
	building.lesson = skill
