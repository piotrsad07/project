class_name SaveWorkerSerializer
extends RefCounted
## Workers and the game clock <-> Dictionary.
## Worker entry: {"id": int, "mother": int, "father": int (settler ids, 0 = none), "unit": id, "name": String, "x": int, "y": int, "home": building index (-1 none),
## "workplace": building index (-1 none), "mount": stable building index (-1 none), "carried_resource": id or "", "carried_amount": int,
## "hunger": float, "skills": {skill id: experience}, "gender": "male"/"female", "age": int,
## "traits": [trait id], "last_meal": resource id or "", "hours_since_meal": float}.
## Building index = position in GameState.buildings. Profile fields are optional: a save without
## them guesses the gender from the name and rolls a fresh age and traits.
## "priorities" ({"build", "haul", "clear"}: int) is optional (missing = the defaults).
## "recent_meals" ([resource id]) and "moments" ([{"text", "points", "until_hours"}]) are optional.
## "post" ([x, y, facing x, facing y], only for settlers ordered somewhere) is optional.
## "ill_days" and "untreated_days" are optional (missing = healthy).
## Clock entry: {"total_hours": float, "speed": float, "paused": bool, "season_offset": int (days;
## missing = 0, a game that began in spring)}.
## Jobs and tasks are NOT saved: restored workers are IDLE (assigned ones walk to work on their own).
## Carried goods are restored as they were (carried_resource / carried_amount), nothing is moved.


static func write_clock(clock: GameClock) -> Dictionary:
	return {
		"total_hours": clock.total_hours,
		"speed": clock.speed,
		"paused": clock.paused,
		"season_offset": clock.seasons.offset_days,
	}


static func apply_clock(data: Dictionary, clock: GameClock) -> void:
	clock.total_hours = float(data.get("total_hours", 0.0))
	clock.set_speed(float(data.get("speed", 1)))
	clock.set_paused(bool(data.get("paused", false)))
	clock.seasons.offset_days = maxi(int(data.get("season_offset", 0)), 0)


static func write_workers(system: WorkerSystem, state: GameState) -> Array:
	var result: Array = []
	for worker in system.workers:
		result.append(_write_worker(worker, state))
	return result


static func _write_worker(worker: Worker, state: GameState) -> Dictionary:
	var carried_id := ""
	if worker.carried_resource != null and worker.carried_amount > 0:
		carried_id = String(worker.carried_resource.id)
	var entry := {
		"id": worker.settler_id,
		"mother": worker.mother_id,
		"father": worker.father_id,
		"unit": String(worker.type.id),
		"name": worker.first_name,
		"surname": worker.surname,
		"epithet": worker.epithet,
		"hero": String(worker.hero),
		"partner": worker.partner_id,
		"godparent": worker.godparent_id,
		"heirloom": worker.heirloom.duplicate(),
		"look": worker.look_name,
		"deeds": _deeds(worker),
		"made": SaveBuildingSerializer.write_goods(worker.made),
		"x": worker.tile.x,
		"y": worker.tile.y,
		"home": _index_of(state, worker.home),
		"home_chosen": worker.home_chosen,
		"pinned": worker.pinned,
		"workplace": _index_of(state, worker.workplace),
		"joined": state.assigned_workers(worker.workplace).find(worker) if worker.workplace != null else -1,
		"mount": _index_of(state, worker.mount),
		"carried_resource": carried_id,
		"carried_amount": worker.carried_amount if carried_id != "" else 0,
		"hunger": (worker.task as EatTask).hunger_to_save() if worker.task is EatTask else worker.hunger,
		"ill_days": worker.ill_days,
		"untreated_days": worker.untreated_days,
		"health": worker.health,
		"bleed_hours": worker.bleed_hours,
		"lying": worker.lying_hours,
		"ration": String(worker.ration.id) if worker.ration != null else "",
		"ration_units": worker.ration_units,
		"scars": worker.scars.map(func(id: StringName) -> String: return String(id)),
		"charge": worker.charge,
		"formation": String(worker.formation),
		"skills": worker.skills.to_dictionary(),
		"passions": worker.skills.passions_to_dictionary(),
		"gender": "female" if worker.is_female() else "male",
		"age": worker.age,
		"year_days": worker.year_days,
		"days_until_known": worker.days_until_known,
		"traits": _trait_ids(worker),
		"last_meal": String(worker.last_meal.id) if worker.last_meal != null else "",
		"hours_since_meal": worker.hours_since_meal,
		"recent_meals": worker.recent_meals.map(func(food: ResourceDef) -> String: return String(food.id)),
		"moments": worker.moments.duplicate(true),
		"tool_left": worker.tool_left,
		"tool_quality": String(worker.tool_quality),
		"clothes_left": worker.clothes_left,
		"weapon": String(worker.weapon.id) if worker.weapon != null else "",
		"shield": String(worker.shield.id) if worker.shield != null else "",
		"armour": String(worker.armour.id) if worker.armour != null else "",
		"ammo": worker.ammo_count,
		"banner": worker.carries_banner,
		"priorities": worker.priorities.to_dictionary(),
		"ambition": String(worker.ambition),
		"ambition_skill": String(worker.ambition_skill),
		"ambition_done": worker.ambition_done,
		"rival": worker.rival_id,
		"rival_since": worker.rival_since,
	}
	if worker.has_post():
		entry["post"] = [worker.post.x, worker.post.y, worker.post_facing.x, worker.post_facing.y]
	return entry


static func _index_of(state: GameState, building: PlacedBuilding) -> int:
	if building == null:
		return -1
	return state.buildings.find(building)


static func _building_at(buildings: Array[PlacedBuilding], index: int) -> PlacedBuilding:
	if index < 0 or index >= buildings.size():
		return null
	return buildings[index]


## `buildings` = result of SaveBuildingSerializer.apply (index -> building).
## Uses WorkerSystem.add_restored_worker, then state.assign_worker for workplaces.
static func apply_workers(data: Array, system: WorkerSystem, state: GameState, buildings: Array[PlacedBuilding], ctx: SaveContext) -> Array[Worker]:
	var result: Array[Worker] = []
	for entry in data:
		# A skipped worker leaves a null, so pile owner indexes stay right.
		result.append(_restore_worker(entry, system, state, buildings, ctx))
	_restore_ids(data, result, system)
	_restore_joining_order(data, result, state)
	return result


## Older saves have no "joined": their crews stay in the order of the settler list.
static func _restore_joining_order(data: Array, restored: Array[Worker], state: GameState) -> void:
	var places: Array[Vector2i] = []   # x = "joined", y = the settler's place in the list
	for index in restored.size():
		if restored[index] != null:
			places.append(Vector2i(int((data[index] as Dictionary).get("joined", -1)), index))
	places.sort()
	var order: Array[Worker] = []
	for place in places:
		order.append(restored[place.y])
	state.restore_joining_order(order)


## Gives every restored settler the saved number. Older saves have none: those keep the number
## given while loading.
static func _restore_ids(data: Array, restored: Array[Worker], system: WorkerSystem) -> void:
	for index in restored.size():
		var worker := restored[index]
		if worker == null:
			continue
		var entry: Dictionary = data[index]
		worker.settler_id = int(entry.get("id", worker.settler_id))
		worker.mother_id = int(entry.get("mother", 0))
		worker.father_id = int(entry.get("father", 0))
		_restore_names(entry, worker, system)
		worker.home_chosen = bool(entry.get("home_chosen", false))
		worker.pinned = bool(entry.get("pinned", false))
		system.next_settler_id = maxi(system.next_settler_id, worker.settler_id + 1)


static func _deeds(worker: Worker) -> Dictionary:
	var result := {}
	for id in worker.deeds:
		result[String(id)] = worker.deeds[id]
	return result


## Surname, earned name and family. Older saves have none: they get a surname now.
static func _restore_names(entry: Dictionary, worker: Worker, system: WorkerSystem) -> void:
	worker.surname = str(entry["surname"]) if entry.has("surname") else system.family.pick_surname(worker.type)
	worker.epithet = str(entry.get("epithet", ""))
	worker.partner_id = int(entry.get("partner", 0))
	worker.godparent_id = int(entry.get("godparent", 0))
	worker.heirloom = TiesState.read_item(entry.get("heirloom", {}))
	worker.look_name = str(entry.get("look", worker.first_name))
	var saved: Variant = entry.get("deeds", {})
	if saved is Dictionary:
		for id in saved:
			worker.deeds[StringName(str(id))] = int(saved[id])


static func _restore_worker(entry: Dictionary, system: WorkerSystem, state: GameState, buildings: Array[PlacedBuilding], ctx: SaveContext) -> Worker:
	var unit := ctx.find_unit(StringName(entry.get("unit", "")))
	if unit == null:
		push_warning("Save: unknown unit '%s', worker skipped" % entry.get("unit", ""))
		return null
	var area := state.map.rect()
	var tile := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0))) \
			.clamp(area.position, area.end - Vector2i.ONE)
	var home := _building_at(buildings, int(entry.get("home", -1)))
	var worker := system.add_restored_worker(unit, String(entry.get("name", "")), tile, home)
	_restore_condition(entry, worker, ctx)
	var workplace := _building_at(buildings, int(entry.get("workplace", -1)))
	if workplace != null and not worker.is_child():
		state.assign_worker(worker, workplace)
	var post: Array = entry.get("post", [])   # older saves have none
	if post.size() == 4 and not worker.is_child():
		var area_end := state.map.rect().end - Vector2i.ONE
		worker.post = Vector2i(int(post[0]), int(post[1])).clamp(state.map.rect().position, area_end)
		worker.post_facing = Vector2i(int(post[2]), int(post[3]))
	var stable := _building_at(buildings, int(entry.get("mount", -1)))
	if stable != null and stable.herd != null and stable.herd.has_free_mount():
		stable.herd.add_rider(worker, stable)
	# After the job, so taking it doesn't empty the hands; SaveLoadService puts the goods away.
	_restore_carried(entry, worker, ctx)
	return worker


## Everything about the person that does not depend on where they are (also for those away).
static func _restore_condition(entry: Dictionary, worker: Worker, ctx: SaveContext) -> void:
	worker.hunger = clampf(float(entry.get("hunger", _full_hunger(ctx))), 0.0, _full_hunger(ctx))
	worker.ill_days = maxi(int(entry.get("ill_days", 0)), 0)
	worker.untreated_days = maxi(int(entry.get("untreated_days", 0)), 0)
	worker.health = clampi(int(entry.get("health", worker.health)), 1, 100)   # older saves: unhurt
	worker.bleed_hours = maxi(int(entry.get("bleed_hours", -1)), -1)
	var lying := int(entry.get("lying", -1))   # older saves: on their feet
	if lying >= 0:
		worker.lie_down(lying)
	worker.ration = ctx.find_resource(StringName(str(entry.get("ration", ""))))
	worker.ration_units = int(entry.get("ration_units", 0))
	for scar in entry.get("scars", []):   # older saves: none
		worker.scars.append(StringName(str(scar)))
	worker.hero = StringName(str(entry.get("hero", "")))
	worker.charge = bool(entry.get("charge", false))
	worker.carries_banner = bool(entry.get("banner", false))
	worker.formation = StringName(str(entry.get("formation", "")))
	var saved_skills: Variant = entry.get("skills", {})   # older saves have none: a fresh worker
	if saved_skills is Dictionary:
		worker.skills.load_dictionary(saved_skills)
	_restore_profile(entry, worker, ctx)
	_restore_mood(entry, worker, ctx)
	# Saves from before the tiers only know "fine", which had the numbers of Superior.
	var old_quality := "superior" if bool(entry.get("tool_fine", false)) else ""
	worker.tool_quality = StringName(str(entry.get("tool_quality", old_quality)))
	worker.tool_left = int(entry.get("tool_left", worker.tool_left))   # older saves: a new tool
	worker.clothes_left = maxi(int(entry.get("clothes_left", 0)), 0)
	worker.weapon = ctx.find_resource(StringName(str(entry.get("weapon", ""))))
	worker.shield = ctx.find_resource(StringName(str(entry.get("shield", ""))))
	worker.armour = ctx.find_resource(StringName(str(entry.get("armour", ""))))
	worker.ammo_count = maxi(int(entry.get("ammo", 0)), 0) if worker.ammo_good() != null else 0
	var saved_priorities: Variant = entry.get("priorities", {})   # older saves: the defaults
	if saved_priorities is Dictionary:
		worker.priorities.load_dictionary(saved_priorities)
	var saved_passions: Variant = entry.get("passions", {})
	if saved_passions is Dictionary:
		worker.skills.load_passions(saved_passions, worker.type.passions)
	_restore_story(entry, worker)
	worker.refresh_move_speed()


## Older saves have none of these: a dream is picked later, and there is no rival.
static func _restore_story(entry: Dictionary, worker: Worker) -> void:
	worker.ambition = StringName(str(entry.get("ambition", "")))
	worker.ambition_skill = StringName(str(entry.get("ambition_skill", "")))
	worker.ambition_done = bool(entry.get("ambition_done", false))
	worker.rival_id = int(entry.get("rival", 0))
	worker.rival_since = int(entry.get("rival_since", 0))


## Older saves have neither: no remembered meals or moments.
static func _restore_mood(entry: Dictionary, worker: Worker, ctx: SaveContext) -> void:
	worker.recent_meals.clear()
	for id in entry.get("recent_meals", []):
		var food := ctx.find_resource(StringName(str(id)))
		if food != null:
			worker.recent_meals.append(food)
	worker.moments.clear()
	for moment in entry.get("moments", []):
		worker.moments.append({"text": str(moment.get("text", "")), "points": int(moment.get("points", 0)),
				"until_hours": float(moment.get("until_hours", 0.0))})


## A save without "hunger" (version 1) gives a full worker, not an empty one.
static func _full_hunger(ctx: SaveContext) -> float:
	return ctx.hunger_def.max_hunger if ctx.hunger_def != null else 100.0


static func _restore_carried(entry: Dictionary, worker: Worker, ctx: SaveContext) -> void:
	worker.made = SaveBuildingSerializer.read_goods(entry.get("made", {}), ctx)
	var id := String(entry.get("carried_resource", ""))
	if id == "":
		return
	var resource := ctx.find_resource(StringName(id))
	var amount := int(entry.get("carried_amount", 0))
	if resource == null or amount <= 0:
		return
	worker.carried_resource = resource
	worker.carried_amount = amount


static func _trait_ids(worker: Worker) -> Array:
	var ids: Array = []
	for item in worker.traits:
		ids.append(String(item.id))
	return ids


## Gender, age, traits and last meal. Older saves have none of these: the gender is guessed from
## the name and the age and traits are rolled fresh.
static func _restore_profile(entry: Dictionary, worker: Worker, ctx: SaveContext) -> void:
	if not entry.has("gender"):
		WorkerProfiles.roll(worker, RandomNumberGenerator.new())
		worker.gender = WorkerProfiles.guess_gender(worker.type, worker.display_name)
		return
	worker.gender = Worker.Gender.FEMALE if String(entry["gender"]) == "female" else Worker.Gender.MALE
	worker.age = int(entry.get("age", worker.age))
	worker.year_days = int(entry.get("year_days", 0))
	worker.days_until_known = maxi(int(entry.get("days_until_known", 0)), 0)
	worker.traits.clear()
	var catalog := worker.type.traits
	for id in entry.get("traits", []):
		var found: TraitDef = catalog.find(StringName(id)) if catalog != null else null
		if found != null:
			worker.traits.append(found)
	var meal_id := String(entry.get("last_meal", ""))
	worker.last_meal = ctx.find_resource(StringName(meal_id)) if meal_id != "" else null
	worker.hours_since_meal = float(entry.get("hours_since_meal", -1.0))
