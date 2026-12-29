class_name SetSkillLevelCommand
extends Command
## Debug builds only (the debug overlay's keys): puts a settler's skill at a level, within the cap.

var worker: Worker
var skill: SkillDef
var level: int


func _init(target: Worker, changed_skill: SkillDef, new_level: int) -> void:
	worker = target
	skill = changed_skill
	level = new_level


func is_valid(_state: GameState) -> bool:
	return worker != null and skill != null


func apply(_state: GameState) -> void:
	worker.skills.xp[skill.id] = clampi(level, 0, worker.skills.cap(skill)) * skill.xp_per_level
	worker.refresh_move_speed()
	worker.state_changed.emit()
