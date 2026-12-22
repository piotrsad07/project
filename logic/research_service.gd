class_name ResearchService
extends RefCounted
## What has been researched, what is being studied, and what is still locked.
## Without a catalog (most tests) nothing is locked.

## Sent when the active research, its points or the done list change.
signal changed
## Sent when a research is finished.
signal completed(research: ResearchDef)

var catalog: ResearchCatalog
var done: Array[StringName] = []
## The research scholars are working on, or null.
var active: ResearchDef
## Points per research id that was started (switching research keeps them).
var progress: Dictionary[StringName, float] = {}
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


## True if it can be started now: open, not already active, and paid or affordable.
func can_start(research: ResearchDef) -> bool:
	if research == null or research == active or not UnlockTree.is_available(research, done):
		return false
	return progress.has(research.id) or _state.stockpile.can_afford(research.cost)


## Makes it the active research, without checks. Use execute(StartResearchCommand) instead.
func start(research: ResearchDef) -> void:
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
	completed.emit(research)


## {"done": [id, ...], "active": id or "", "progress": {id: points}}
func write() -> Dictionary:
	var points := {}
	for id in progress:
		points[String(id)] = progress[id]
	return {
		"done": done.map(func(id: StringName) -> String: return String(id)),
		"active": String(active.id) if active != null else "",
		"progress": points,
	}


## Puts saved research back (older saves have none). Ids no longer in the catalog are dropped.
func read(data: Dictionary) -> void:
	done.clear()
	progress.clear()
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


## Without a catalog there is nothing to compare with, so every id is kept.
func _is_known(id: StringName) -> bool:
	return catalog == null or catalog.find(id) != null
