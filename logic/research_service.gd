class_name ResearchService
extends RefCounted
## What has been researched, what is being studied, and what is still locked.
## Without a catalog (most tests) nothing is locked.

## Sent when the active research, its points, the queue or the done list change.
signal changed
## Sent when a research is finished.
signal completed(research: ResearchDef)

var catalog: ResearchCatalog
var done: Array[StringName] = []
## The research scholars are working on, or null.
var active: ResearchDef
## Points per research id that was started (switching research keeps them).
var progress: Dictionary[StringName, float] = {}
## Research ids to study after the active one, next first. Goods are paid when one starts.
var queue: Array[StringName] = []
var _state: GameState


func _init(state: GameState) -> void:
	_state = state


## The research that must be done before this building may be placed, or null if it is free.
func lock_for(type: BuildingDef) -> ResearchDef:
	if catalog == null:
		return null
	for research in catalog.researches:
		if type in research.unlocks_buildings and not research.id in done:
			return research
	return null


func points_of(research: ResearchDef) -> float:
	return progress.get(research.id, 0.0)


## True while some research in the catalog is not done.
func has_open() -> bool:
	return catalog != null and catalog.researches.any(
			func(research: ResearchDef) -> bool: return not research.id in done)


## True if it can be started now: open, not already active, and paid or affordable.
func can_start(research: ResearchDef) -> bool:
	if research == null or research == active or not UnlockTree.is_available(research, done):
		return false
	return progress.has(research.id) or _state.stockpile.can_afford(research.cost)


## Makes it the active research, without checks. Use execute(StartResearchCommand) instead.
func start(research: ResearchDef) -> void:
	# A research that is switched away from goes back to the front of the queue, if there is one.
	if active != null and not queue.is_empty():
		queue.push_front(active.id)
	_begin(research)


## True if it can be queued: not done, active or queued, and what it needs is done or ahead of it.
func can_queue(research: ResearchDef) -> bool:
	if research == null or research == active or research.id in done or research.id in queue:
		return false
	return UnlockTree.is_available(research, _planned())


## Puts it at the end of the queue (starting it at once if nothing is being studied).
## Without checks: use execute(QueueResearchCommand) instead.
func enqueue(research: ResearchDef) -> void:
	queue.append(research.id)
	if not start_next():
		changed.emit()


## Takes it out of the queue, and with it whatever was only queued because of it.
func dequeue(research: ResearchDef) -> void:
	queue.erase(research.id)
	var planned: Array[StringName] = done.duplicate()
	if active != null:
		planned.append(active.id)
	for id in queue.duplicate():
		if UnlockTree.is_available(catalog.find(id), planned):
			planned.append(id)
		else:
			queue.erase(id)
	changed.emit()


## The queued research whose turn it is, or null. It may still be waiting for its goods.
func next_in_line() -> ResearchDef:
	if catalog == null:
		return null
	for id in queue:
		var research := catalog.find(id)
		if UnlockTree.is_available(research, done):
			return research
	return null


## Starts the next queued research if nothing is being studied and its goods are there.
func start_next() -> bool:
	if active != null or queue.is_empty():
		return false
	var research := next_in_line()
	if research == null or not can_start(research):
		return false
	_begin(research)
	return true


## Everything done, being studied or queued.
func _planned() -> Array[StringName]:
	var planned: Array[StringName] = done.duplicate()
	if active != null:
		planned.append(active.id)
	planned.append_array(queue)
	return planned


func _begin(research: ResearchDef) -> void:
	queue.erase(research.id)
	if not progress.has(research.id):
		_state.stockpile.spend(research.cost)
		progress[research.id] = 0.0
	active = research
	changed.emit()


func add_points(amount: float) -> void:
	if active == null:
		return
	progress[active.id] = points_of(active) + amount
	if progress[active.id] >= active.points:
		_finish(active)
	changed.emit()


func _finish(research: ResearchDef) -> void:
	done.append(research.id)
	progress.erase(research.id)
	active = null
	for material_id in research.reveals_materials:
		_state.execute(RevealDepositsCommand.new(material_id))
	# What this closes for good is dropped, with anything queued behind it.
	for id in research.excludes:
		progress.erase(id)
		if id in queue:
			dequeue(catalog.find(id))
	completed.emit(research)
	start_next()


## {"done": [id, ...], "active": id or "", "progress": {id: points}, "queue": [id, ...]}
func write() -> Dictionary:
	var points := {}
	for id in progress:
		points[String(id)] = progress[id]
	return {
		"done": done.map(func(id: StringName) -> String: return String(id)),
		"active": String(active.id) if active != null else "",
		"progress": points,
		"queue": queue.map(func(id: StringName) -> String: return String(id)),
	}


## Puts saved research back (older saves have none). Ids no longer in the catalog are dropped.
func read(data: Dictionary) -> void:
	done.clear()
	progress.clear()
	queue.clear()
	active = null
	for id in data.get("done", []):
		if _is_known(StringName(id)):
			done.append(StringName(id))
	var points: Dictionary = data.get("progress", {})
	for id: String in points:
		if _is_known(StringName(id)):
			progress[StringName(id)] = float(points[id])
	if catalog != null:
		active = catalog.find(StringName(data.get("active", "")))
	for id in data.get("queue", []):
		var queued := StringName(id)
		if _is_known(queued) and not queued in done and not queued in queue:
			queue.append(queued)


## Without a catalog there is nothing to compare with, so every id is kept.
func _is_known(id: StringName) -> bool:
	return catalog == null or catalog.find(id) != null
