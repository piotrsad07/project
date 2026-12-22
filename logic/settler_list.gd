class_name SettlerList
extends RefCounted
## The settler list's columns and sorting. No nodes.

enum Column { NAME, AGE, JOB, HOME, SKILL }

const TITLES: Array[String] = ["Name", "Age", "Job", "Home", "Best skill"]
const HOMELESS_TEXT := "Homeless"
const NO_SKILL_TEXT := "-"


## The settlers ordered by a column. Ascending means A to Z, youngest first, homeless first and
## the highest skill first; `reversed` turns it round. Equal rows are ordered by name.
static func sorted(workers: Array[Worker], column: Column, reversed: bool = false) -> Array[Worker]:
	var result: Array[Worker] = workers.duplicate()
	result.sort_custom(func(a: Worker, b: Worker) -> bool:
		var order := _compare(a, b, column)
		if order == 0:
			return a.display_name.naturalnocasecmp_to(b.display_name) < 0
		return order > 0 if reversed else order < 0)
	return result


## The text of one cell.
static func cell(worker: Worker, column: Column) -> String:
	match column:
		Column.NAME:
			return worker.display_name
		Column.AGE:
			return str(worker.age)
		Column.JOB:
			return worker.profession_name()
		Column.HOME:
			return worker.home.display_name if worker.home != null else HOMELESS_TEXT
	var skill := best_skill(worker)
	return "%s %d" % [skill.display_name, worker.skills.level(skill)] if skill != null else NO_SKILL_TEXT


## The skill with the highest level and progress, or null for a settler without any.
static func best_skill(worker: Worker) -> SkillDef:
	var best: SkillDef = null
	if worker.type.skills == null:
		return best
	for skill in worker.type.skills.skills:
		if best == null or _score(worker, skill) > _score(worker, best):
			best = skill
	return best


static func _score(worker: Worker, skill: SkillDef) -> float:
	return worker.skills.level(skill) + worker.skills.level_progress(skill)


static func _compare(a: Worker, b: Worker, column: Column) -> int:
	match column:
		Column.AGE:
			return signi(a.age - b.age)
		Column.HOME:
			var first := a.home.display_name if a.home != null else ""
			var second := b.home.display_name if b.home != null else ""
			return first.naturalnocasecmp_to(second)
		Column.SKILL:
			return signi(int(signf(_best_score(b) - _best_score(a))))
	return cell(a, column).naturalnocasecmp_to(cell(b, column))


static func _best_score(worker: Worker) -> float:
	var skill := best_skill(worker)
	return _score(worker, skill) if skill != null else -1.0
