class_name Heirlooms
extends RefCounted
## A settler's first masterwork becomes a named fine tool (one per family name). It passes to a
## grown child, else a godchild, else husband or wife, when the owner becomes an elder or dies.
## It burns with the owner's house. No nodes.

var def: TiesDef
var _state: GameState
var _system: WorkerSystem


func _init(ties_def: TiesDef, state: GameState, system: WorkerSystem) -> void:
	def = ties_def
	_state = state
	_system = system
	system.life.masterwork_made.connect(_on_masterwork)
	system.fire.burning_down.connect(_on_burning_down)


## Call when a new game day starts: elders hand over, and held tools find an heir.
func on_new_day() -> void:
	for owner in _system.workers:
		if not owner.heirloom.is_empty() and owner.is_elder():
			var heir := _heir(owner.settler_id, false)
			if heir != null:
				var item := owner.heirloom
				owner.heirloom = {}
				owner.state_changed.emit()
				_give(item, heir)
	for waiting in _state.ties.held.duplicate():
		var heir := _heir(waiting["owner"], true)
		if heir != null:
			_state.ties.held.erase(waiting)
			_give(waiting["item"], heir)
		elif not _someone_may_grow_up(waiting["owner"]):
			_state.ties.held.erase(waiting)


func on_death(worker: Worker) -> void:
	if worker.heirloom.is_empty():
		return
	var item := worker.heirloom
	worker.heirloom = {}
	var heir := _heir(worker.settler_id, true)
	if heir != null:
		_give(item, heir)
	elif _someone_may_grow_up(worker.settler_id):
		_state.ties.held.append({"owner": worker.settler_id, "item": item})


func _on_masterwork(worker: Worker, skill: SkillDef) -> void:
	if not worker.heirloom.is_empty() or _family_has_one(worker.surname):
		return
	var thing: String = def.heirloom_names.get(skill.id, def.heirloom_default_name)
	worker.heirloom = {"name": "%s's %s" % [worker.first_name, thing], "skill": String(skill.id),
			"family": worker.surname}
	_tell(def.heirloom_made_text.format({"name": worker.display_name, "item": worker.heirloom["name"]}), worker)
	worker.state_changed.emit()


func _on_burning_down(building: PlacedBuilding) -> void:
	for worker in _system.workers_of(building):
		if worker.heirloom.is_empty():
			continue
		var text := def.heirloom_lost_text.format({"item": worker.heirloom["name"]})
		worker.heirloom = {}
		_system.happiness.add_moment(worker, "Lost the family heirloom", def.heirloom_lost_points)
		_tell(text, worker)
	_system.happiness.refresh()


func _family_has_one(surname: String) -> bool:
	var of_family := func(item: Dictionary) -> bool: return not item.is_empty() and item["family"] == surname
	return _system.workers.any(func(w: Worker) -> bool: return of_family.call(w.heirloom)) \
			or _state.ties.held.any(func(waiting: Dictionary) -> bool: return of_family.call(waiting["item"]))


func _give(item: Dictionary, heir: Worker) -> void:
	heir.heirloom = item
	_tell(def.heirloom_passed_text.format({"item": item["name"], "name": heir.display_name}), heir)
	heir.state_changed.emit()


## Eldest grown child, else godchild, else husband or wife; null if none can take it now.
## A living elder only hands it to someone who is not an elder.
func _heir(owner_id: int, owner_gone: bool) -> Worker:
	for id in _system.family.children(owner_id) + _system.family.godchildren(owner_id):
		var heir := _system.worker_by_id(id)
		if heir != null and not heir.is_child() and not heir.is_elder() and heir.heirloom.is_empty():
			return heir
	var partner := _system.worker_by_id(_system.family.partner(owner_id))
	if partner != null and partner.heirloom.is_empty() and (owner_gone or not partner.is_elder()):
		return partner
	return null


func _someone_may_grow_up(owner_id: int) -> bool:
	for id in _system.family.children(owner_id) + _system.family.godchildren(owner_id):
		var young := _system.worker_by_id(id)
		if (young != null and young.is_child()) or _system.family.is_away(id):
			return true
	return false


func _tell(text: String, who: Worker) -> void:
	_state.chronicle.add(&"heirloom", text, [who])
	_state.messages.add(&"people", text, who)
