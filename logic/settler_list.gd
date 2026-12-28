class_name SettlerList
extends RefCounted
## The settler list's columns, sorting and filters. No nodes.

enum Column { NAME, AGE, JOB, HOME, SKILL, HAPPINESS, HUNGER }

const TITLES: Array[String] = ["Name", "Age", "Job", "Home", "Best skill", "Happiness", "Hunger"]
const HOMELESS_TEXT := "Homeless"
const NO_SKILL_TEXT := "-"


## The settlers ordered by a column. Ascending means A to Z, youngest first, homeless first, the
## highest skill first, and the unhappiest and hungriest first; `reversed` turns it round. Equal
## rows are ordered by name. Pinned settlers stay on top either way.
static func sorted(workers: Array[Worker], column: Column, reversed: bool = false) -> Array[Worker]:
	var result: Array[Worker] = workers.duplicate()
	result.sort_custom(func(a: Worker, b: Worker) -> bool:
		if a.pinned != b.pinned:
			return a.pinned
		var order := _compare(a, b, column)
		if order == 0:
			return a.display_name.naturalnocasecmp_to(b.display_name) < 0
		return order > 0 if reversed else order < 0)
	return result


## True if the settler passes the filters: `search` is part of the name or the job (capitals
## don't matter), `homeless_only` keeps those without a home, and `passion_skill` keeps those
## with a passion for that skill (null = anyone).
static func matches(worker: Worker, search: String, homeless_only: bool = false, passion_skill: SkillDef = null) -> bool:
	if homeless_only and worker.home != null:
		return false
	if passion_skill != null and worker.skills.special_passion(passion_skill) == null:
		return false
	var wanted := search.strip_edges()
	return wanted == "" or worker.display_name.containsn(wanted) or WorkerText.profession_name(worker).containsn(wanted)


## Every skill any of these settlers can have, in catalog order.
static func skills_of(workers: Array[Worker]) -> Array[SkillDef]:
	var result: Array[SkillDef] = []
	for worker in workers:
		if worker.type.skills == null:
			continue
		for skill in worker.type.skills.skills:
			if not result.has(skill):
				result.append(skill)
	return result


## The text of one cell.
static func cell(worker: Worker, column: Column) -> String:
	match column:
		Column.NAME:
			return worker.display_name
		Column.AGE:
			return str(worker.age)
		Column.JOB:
			return WorkerText.profession_name(worker)
		Column.HOME:
			return worker.home.display_name if worker.home != null else HOMELESS_TEXT
		Column.HAPPINESS:
			return str(worker.happiness)
		Column.HUNGER:
			return str(int(worker.hunger))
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
		Column.HAPPINESS:
			return signi(a.happiness - b.happiness)
		Column.HUNGER:
			return signi(int(a.hunger) - int(b.hunger))
	return cell(a, column).naturalnocasecmp_to(cell(b, column))


static func _best_score(worker: Worker) -> float:
	var skill := best_skill(worker)
	return _score(worker, skill) if skill != null else -1.0
