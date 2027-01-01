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
	result["outposts"] = stories.caravans.outposts.map(func(outpost: Dictionary) -> Dictionary:
		return _write_group(outpost, state))
	result["caravans"] = stories.caravans.trips.map(func(trip: Dictionary) -> Dictionary:
		return _write_group(trip, state))
	result["their_caravans"] = stories.caravans.theirs.duplicate(true)
	result["plea"] = stories.caravans.plea.duplicate()
	var seen := {}
	for kind in stories.heroes.lost_day:
		seen[String(kind)] = stories.heroes.lost_day[kind]
	result["heroes"] = seen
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
	for made: Dictionary in data.get("outposts", []):
		var outpost := _read_group(made, unit, system, ctx)
		if stories.caravans.kind_of(str(made.get("kind", ""))) != null and not outpost["members"].is_empty():
			stories.caravans.outposts.append(outpost)
	for made: Dictionary in data.get("caravans", []):
		stories.caravans.trips.append(_read_group(made, unit, system, ctx))
	for made: Dictionary in data.get("their_caravans", []):
		var cart := made.duplicate(true)
		cart["from"] = int(cart["from"])
		cart["to"] = int(cart["to"])
		for id: Variant in cart["cargo"]:
			cart["cargo"][id] = int(cart["cargo"][id])
		if _state.region.place(cart["from"]) != null and _state.region.place(cart["to"]) != null:
			stories.caravans.theirs.append(cart)
	var plea: Dictionary = data.get("plea", {})
	if not plea.is_empty() and _state.region.place(int(plea["place"])) != null:
		stories.caravans.plea = {"place": int(plea["place"]), "until": int(plea["until"])}
	var seen: Dictionary = data.get("heroes", {})
	for kind: String in seen:
		stories.heroes.lost_day[StringName(kind)] = int(seen[kind])
	stories.rivalry.refresh()


## An outpost or a caravan: everything in it but its people is plain data already.
static func _write_group(group: Dictionary, state: GameState) -> Dictionary:
	var result := group.duplicate(true)
	result["cell"] = [group["cell"].x, group["cell"].y]
	result["members"] = group["members"].map(func(w: Worker) -> Dictionary: return SaveWorkerSerializer._write_worker(w, state))
	return result


static func _read_group(entry: Dictionary, unit: UnitDef, system: WorkerSystem, ctx: SaveContext) -> Dictionary:
	var group := entry.duplicate(true)
	var members: Array[Worker] = []
	for saved: Dictionary in entry.get("members", []):
		if ctx.find_unit(StringName(str(saved.get("unit", "")))) != null:
			members.append(_read_away(saved, unit, system, ctx))
	group["members"] = members
	group["cell"] = Vector2i(int(entry["cell"][0]), int(entry["cell"][1]))
	for key in ["cargo", "take"]:
		if entry.has(key):
			var goods := {}
			for id: Variant in entry[key]:
				goods[str(id)] = int(entry[key][id])
			group[key] = goods
	return group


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
	worker.home_chosen = bool(entry.get("home_chosen", false))
	worker.pinned = bool(entry.get("pinned", false))
	SaveWorkerSerializer._restore_condition(entry, worker, ctx)
	SaveWorkerSerializer._restore_carried(entry, worker, ctx)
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
