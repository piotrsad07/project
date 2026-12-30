class_name AmbitionSystem
extends RefCounted
## Every adult has one dream for life (AmbitionDef). It can't be bought: it comes true through
## how the village is run, and then lasts. Which dream follows from the settler's number and
## the map seed, so a loaded game or a replay picks the same one. No nodes.

var catalog: AmbitionCatalog = load("res://data/ambitions.tres")
var _state: GameState
var _system: WorkerSystem
var _social: SocialSystem


func _init(state: GameState, system: WorkerSystem, social: SocialSystem) -> void:
	_state = state
	_system = system
	_social = social
	state.stranger_welcomed.connect(ensure)


func on_new_day() -> void:
	for worker in _system.workers:
		ensure(worker)
		if not worker.ambition_done and _is_true(catalog.find(worker.ambition), worker):
			_fulfil(catalog.find(worker.ambition), worker)


## Gives every adult without a dream one.
func assign_missing() -> void:
	for worker in _system.workers:
		ensure(worker)


## Gives an adult without a dream one that isn't already true.
func ensure(worker: Worker) -> void:
	if worker.is_child() or catalog.find(worker.ambition) != null:
		return
	var crafts := _craft_skills(worker)
	var options: Array[AmbitionDef] = []
	for item in catalog.ambitions:
		match item.goal:
			AmbitionDef.Goal.HOME_BY_WATER:
				if _map_has_water() and not _is_true(item, worker):
					options.append(item)
			AmbitionDef.Goal.MASTER_CRAFT:
				if crafts.any(func(skill: SkillDef) -> bool: return worker.skills.level(skill) < item.craft_level):
					options.append(item)
			AmbitionDef.Goal.MARRY_AWAY:
				if _system.family.partner(worker.settler_id) == 0 and worker.age < 30 and not _state.region.places.is_empty():
					options.append(item)
			AmbitionDef.Goal.GO_HOME:
				if _state.region.origin.has(worker.settler_id):
					options.append(item)
			_:
				if not _is_true(item, worker):
					options.append(item)
	if options.is_empty():
		return
	var seed_value := _state.map_settings.map_seed if _state.map_settings != null else 0
	var roll := absi(hash("%d:%d" % [seed_value, worker.settler_id]))
	var picked := options[roll % options.size()]
	worker.ambition = picked.id
	worker.ambition_done = false
	worker.ambition_skill = &""
	if picked.goal == AmbitionDef.Goal.MASTER_CRAFT:
		crafts = crafts.filter(func(skill: SkillDef) -> bool: return worker.skills.level(skill) < picked.craft_level)
		@warning_ignore("integer_division")
		worker.ambition_skill = crafts[(roll / options.size()) % crafts.size()].id


## "Dream: A home by the water", or "" for a settler without one.
func describe(worker: Worker) -> String:
	var item := catalog.find(worker.ambition)
	if item == null:
		return ""
	var label := item.display_name.format({"skill": _skill_name(worker)})
	return ("Dream come true: %s" if worker.ambition_done else "Dream: %s") % label


## Job skills this settler has a passion for.
func _craft_skills(worker: Worker) -> Array[SkillDef]:
	var result: Array[SkillDef] = []
	if worker.type.skills == null:
		return result
	for skill in worker.type.skills.skills:
		if skill.category == SkillDef.Category.JOB and worker.skills.special_passion(skill) != null:
			result.append(skill)
	return result


func _skill(worker: Worker) -> SkillDef:
	if worker.type.skills != null:
		for skill in worker.type.skills.skills:
			if skill.id == worker.ambition_skill:
				return skill
	return null


func _skill_name(worker: Worker) -> String:
	var skill := _skill(worker)
	return skill.display_name if skill != null else ""


func _map_has_water() -> bool:
	for y in _state.map.height:
		for x in _state.map.width:
			if _state.map.get_tile(x, y) == MapData.Tile.WATER:
				return true
	return false


func _is_true(item: AmbitionDef, worker: Worker) -> bool:
	if item == null:
		return false
	match item.goal:
		AmbitionDef.Goal.HOME_BY_WATER:
			return worker.home != null and worker.home.cells().any(func(cell: Vector2i) -> bool:
				return WeatherService.is_near_water(_state.map, cell, item.water_reach))
		AmbitionDef.Goal.MASTER_CRAFT:
			var skill := _skill(worker)
			return skill != null and worker.skills.level(skill) >= item.craft_level
		AmbitionDef.Goal.FAMILY:
			return _system.family.partner(worker.settler_id) != 0 \
					and _system.family.has_child(worker.settler_id)
		AmbitionDef.Goal.CLOSE_FRIENDS:
			if _social == null:
				return false
			var close := 0
			for other in _system.workers:
				var bond := _social.bond_of(worker, other) if other != worker else null
				if bond != null and bond.score >= item.friend_score:
					close += 1
			return close >= item.friends_needed
		AmbitionDef.Goal.SAVE_UP, AmbitionDef.Goal.MARRY_AWAY, AmbitionDef.Goal.GO_HOME:
			return _state.region.good_days.get(worker.settler_id, 0) >= item.days_needed
	return false


func _fulfil(item: AmbitionDef, worker: Worker) -> void:
	worker.ambition_done = true
	var skill := _skill(worker)
	if item.goal == AmbitionDef.Goal.MASTER_CRAFT and skill != null and worker.type.passions != null:
		var passion := worker.skills.special_passion(skill)
		if passion != null and passion.id == catalog.passion_before:
			var better := worker.type.passions.find(catalog.passion_after)
			if better != null:
				worker.skills.passions[skill.id] = better
	var text := item.done_text.format({"name": worker.display_name, "skill": _skill_name(worker)})
	_state.chronicle.add(&"ambition", text, [worker])
	_state.messages.add(&"people", text, worker)
	worker.state_changed.emit()
