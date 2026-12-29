class_name BestAtTrade
extends RefCounted
## Who is best at each skill. No nodes.


## One {"skill", "worker"} per skill somebody has trained, in catalog order. Children are left
## out. Highest level first, then the stronger passion, then the most experience.
static func list(workers: Array[Worker]) -> Array[Dictionary]:
	var grown: Array[Worker] = []
	grown.assign(workers.filter(func(worker: Worker) -> bool: return not worker.is_child()))
	var result: Array[Dictionary] = []
	for skill in SettlerList.skills_of(grown):
		var best: Worker = null
		for worker in grown:
			if worker.skills.xp_of(skill) > 0.0 and (best == null or _beats(worker, best, skill)):
				best = worker
		if best != null:
			result.append({"skill": skill, "worker": best})
	return result


static func _beats(a: Worker, b: Worker, skill: SkillDef) -> bool:
	if a.skills.level(skill) != b.skills.level(skill):
		return a.skills.level(skill) > b.skills.level(skill)
	if a.skills.cap(skill) != b.skills.cap(skill):
		return a.skills.cap(skill) > b.skills.cap(skill)
	return a.skills.xp_of(skill) > b.skills.xp_of(skill)
