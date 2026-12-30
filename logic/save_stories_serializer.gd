class_name SaveStoriesSerializer
extends RefCounted
## LifeStories <-> Dictionary: the question of a young settler, who is away (a worker entry, see
## SaveWorkerSerializer) and the wandering master. Older saves have none of it.


static func write(stories: LifeStories, state: GameState) -> Dictionary:
	if stories == null:
		return {}
	var journey := stories.journey
	var master := stories.master
	var result := {
		"asker": journey.asker_id,
		"ask_days": journey.ask_days_left,
		"master": {
			"phase": master.phase,
			"skill": String(master.skill.id) if master.skill != null else "",
			"days": master.days_left,
			"house": state.buildings.find(master.house) if master.house != null else -1,
			"last_year": master.last_year,
		},
	}
	result["parties"] = stories.expeditions.parties.map(func(party: Dictionary) -> Dictionary:
		return _write_party(party, state))
	if journey.away != null:
		result["away"] = SaveWorkerSerializer._write_worker(journey.away, state)
		result["left_day"] = journey.left_day
		result["return_day"] = journey.return_day
	return result


static func apply(data: Dictionary, stories: LifeStories, _state: GameState,
		buildings: Array[PlacedBuilding], system: WorkerSystem, ctx: SaveContext) -> void:
	var journey := stories.journey
	journey.asker_id = int(data.get("asker", 0))
	journey.ask_days_left = int(data.get("ask_days", 0))
	var unit := ctx.find_unit(&"worker")
	var entry: Dictionary = data.get("away", {})
	if not entry.is_empty() and ctx.find_unit(StringName(str(entry.get("unit", "")))) != null:
		journey.away = _read_away(entry, unit, system, ctx)
		journey.left_day = int(data.get("left_day", 0))
		journey.return_day = int(data.get("return_day", 0))
	_read_master(data.get("master", {}), stories.master, buildings, unit)
	_read_parties(data.get("parties", []), stories.expeditions, buildings, system, ctx, unit)
	stories.rivalry.refresh()


static func _write_party(party: Dictionary, state: GameState) -> Dictionary:
	var index := func(building: PlacedBuilding) -> int:
		return state.buildings.find(building) if building != null else -1
	return {
		"members": party["members"].map(func(w: Worker) -> Dictionary: return SaveWorkerSerializer._write_worker(w, state)),
		"cell": [party["cell"].x, party["cell"].y], "place": party["place"], "back": party["back"],
		"homes": party["homes"].map(index), "jobs": party["jobs"].map(index),
	}


static func _read_parties(entries: Array, expeditions: ExpeditionSystem, buildings: Array[PlacedBuilding],
		system: WorkerSystem, ctx: SaveContext, unit: UnitDef) -> void:
	for entry: Dictionary in entries:
		var members: Array[Worker] = []
		var homes: Array = []
		var jobs: Array = []
		var saved: Array = entry.get("members", [])
		for i in saved.size():
			if ctx.find_unit(StringName(str(saved[i].get("unit", "")))) == null:
				continue
			members.append(_read_away(saved[i], unit, system, ctx))
			homes.append(SaveWorkerSerializer._building_at(buildings, int(entry["homes"][i])))
			jobs.append(SaveWorkerSerializer._building_at(buildings, int(entry["jobs"][i])))
		if not members.is_empty():
			expeditions.parties.append({"members": members, "homes": homes, "jobs": jobs,
					"cell": Vector2i(int(entry["cell"][0]), int(entry["cell"][1])),
					"place": int(entry.get("place", 0)), "back": float(entry.get("back", 0.0))})


static func _read_away(entry: Dictionary, unit: UnitDef, system: WorkerSystem, ctx: SaveContext) -> Worker:
	var worker := Worker.new(unit, null, Vector2i.ZERO)
	worker.display_name = str(entry.get("name", ""))
	worker.settler_id = int(entry.get("id", 0))
	worker.mother_id = int(entry.get("mother", 0))
	worker.father_id = int(entry.get("father", 0))
	system.names.reserve(worker.display_name)
	system.next_settler_id = maxi(system.next_settler_id, worker.settler_id + 1)
	SaveWorkerSerializer._restore_names(entry, worker, system)
	SaveWorkerSerializer._restore_profile(entry, worker, ctx)
	SaveWorkerSerializer._restore_story(entry, worker)
	var skills: Variant = entry.get("skills", {})
	if skills is Dictionary:
		worker.skills.load_dictionary(skills)
	var passions: Variant = entry.get("passions", {})
	if passions is Dictionary:
		worker.skills.load_passions(passions, unit.passions)
	var priorities: Variant = entry.get("priorities", {})
	if priorities is Dictionary:
		worker.priorities.load_dictionary(priorities)
	return worker


static func _read_master(data: Dictionary, master: MasterSystem, buildings: Array[PlacedBuilding], unit: UnitDef) -> void:
	master.last_year = int(data.get("last_year", 0))
	var phase := int(data.get("phase", MasterSystem.Phase.NONE))
	if phase == MasterSystem.Phase.NONE or unit == null or unit.skills == null:
		return
	for skill in unit.skills.skills:
		if String(skill.id) == str(data.get("skill", "")):
			master.skill = skill
	if master.skill == null:
		return
	var house := SaveWorkerSerializer._building_at(buildings, int(data.get("house", -1)))
	if phase == MasterSystem.Phase.ASKING:
		master.phase = MasterSystem.Phase.ASKING
		master.days_left = int(data.get("days", 1))
	elif house != null:
		master.move_in(house, int(data.get("days", 1)))
