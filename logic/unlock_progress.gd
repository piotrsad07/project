class_name UnlockProgress
extends RefCounted
## How close a locked building is: what its village rank still asks for, or how far its
## research is. Every line is {"text": String, "met": bool}.


## The short line for a card locked by a village rank.
static func rank_short(ranks: RankService, rank: RankDef, system: WorkerSystem) -> String:
	if rank != ranks.next():
		return "%s: become a %s first" % [rank.display_name, ranks.next().display_name]
	var missing := ranks.requirements(rank, system).filter(func(need: Dictionary) -> bool: return not need["met"])
	if missing.is_empty():
		return "%s: almost there" % rank.display_name
	var more := " (+%d more)" % (missing.size() - 1) if missing.size() > 1 else ""
	return "%s: %s%s" % [rank.display_name, missing[0]["goal"], more]


## Everything the rank asks for, with what is met. A later rank lists the next one first.
static func rank_lines(ranks: RankService, rank: RankDef, system: WorkerSystem) -> Array[Dictionary]:
	if rank != ranks.next():
		var first: Array[Dictionary] = [{"text": "Become a %s first" % ranks.next().display_name, "met": false}]
		return first
	return ranks.requirements(rank, system)


## The short line for a card locked by research.
static func research_short(service: ResearchService, research: ResearchDef) -> String:
	var chain := _chain(service, research)
	var before := chain.size() - 1
	if before > 0:
		var first := _study_text(service, chain[0]) if service.points_of(chain[0]) > 0.0 else chain[0].display_name
		if before == 1:
			return "Research: %s, then %s" % [first, research.display_name]
		return "Research: %s and %d more, then %s" % [first, before - 1, research.display_name]
	return "Research: %s" % _study_text(service, research)


## The studies still needed, in the order they can be done.
static func research_lines(service: ResearchService, research: ResearchDef) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for study in _chain(service, research):
		var text := _study_text(service, study)
		# Starting a study costs goods; they are paid once.
		if not study.cost.is_empty() and not service.progress.has(study.id):
			text += " (costs %s to start)" % StockpileService.describe(study.cost)
		lines.append({"text": text, "met": false})
	return lines


static func _study_text(service: ResearchService, research: ResearchDef) -> String:
	var percent := int(100.0 * service.points_of(research) / research.points)
	if percent <= 0 and research != service.active:
		return "%s (not started)" % research.display_name
	return "%s (%d%% studied)" % [research.display_name, percent]


## The unfinished research up to and including this one, earliest first.
static func _chain(service: ResearchService, research: ResearchDef) -> Array[ResearchDef]:
	var result: Array[ResearchDef] = []
	_add_to_chain(service, research, result)
	return result


static func _add_to_chain(service: ResearchService, research: ResearchDef, chain: Array[ResearchDef]) -> void:
	if research.id in service.done or research in chain:
		return
	var needed: Array = research.prerequisites
	if not research.needs_all and not needed.is_empty():
		var any_done := needed.any(func(node: UnlockNodeDef) -> bool: return node.id in service.done)
		needed = [] if any_done else needed.slice(0, 1)
	for node: UnlockNodeDef in needed:
		if node is ResearchDef:
			_add_to_chain(service, node as ResearchDef, chain)
	chain.append(research)
