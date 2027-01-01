class_name SaveBuildingSerializer
extends RefCounted
## Buildings <-> Array of Dictionary.
## Entry order = GameState.buildings order. Entry: {"type": id, "x": int, "y": int, "rotation": int,
## "site": bool, "progress": float, "storage": {resource_id: amount}, "has_custom_work_area": bool,
## "work_area": [x, y, w, h], "owner_worker": int (index in WorkerSystem.workers, -1 none)}.
## "upgrade": true for an upgrade site (see GameState.add_upgrade_site).
## "move_of": index of the building this move site is for, -1 none (missing in old saves).
## "flames", "fire_damage": a burning building (missing in old saves = not burning).
## "herd": the animals of a pen (see Herd.to_dictionary; missing = a new herd).
## "refused": [resource_id] switched off for a storehouse (missing = accepts everything).
## "cold": true for a house that got no fuel today (missing in old saves = warm).
## "candle_days": days of candlelight left in a house (missing = dark).
## "work_paused": a paused workplace (missing in old saves = working).
## "closed_places": worker places the player closed; "builders": the builders wanted on a site
## (both missing = the type's normal numbers).
## "crop": id of the crop picked for a farmhouse (missing = the farm's default).
## "fields_resting": true for a farmhouse resting its fields (missing = sowing).
## "crop_rotation": [crop id] a farmhouse takes turns with. Some saves wrote it over "rotation".
## "name": String (display_name, version 2; a missing/empty name in an old save is made fresh with
## GameState.next_name_for after all entries are applied).
## Piles are restored with GameState.add_pile (capacity = saved goods), sites with
## add_construction_site (+ materials deposit + construction.progress), others with add_building.
## Goods are put back with `put_back`, so restoring never clamps or double counts.


static func write(state: GameState, worker_system: WorkerSystem) -> Array:
	var result: Array = []
	for building in state.buildings:
		result.append(_write_one(building, state, worker_system))
	return result


## Returns the restored buildings in the same order as `data` (so indexes match).
## An entry whose type is unknown gives a null at its index, so the other indexes stay right.
static func apply(data: Array, state: GameState, ctx: SaveContext) -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	var unnamed: Array[PlacedBuilding] = []
	for entry in data:
		var building := _apply_one(entry, state, ctx, result)
		result.append(building)
		if building != null:
			_apply_past(building, entry)
		if building != null and not _apply_name(building, entry):
			unnamed.append(building)
	# Second pass, so a fresh name never collides with a saved one.
	for building in unnamed:
		if not building.is_under_construction() and not building.type.is_pile:
			building.display_name = state.next_name_for(building.type, building)
	return result


## After workers exist: pile.owner_worker = workers[index] for entries with an owner.
## `data` and `buildings` must be the same lists given to / returned by `apply`.
static func link_owners(data: Array, buildings: Array[PlacedBuilding], workers: Array[Worker]) -> void:
	var count := mini(data.size(), buildings.size())
	for i in count:
		var index := int(data[i].get("owner_worker", -1))
		if buildings[i] != null and index >= 0 and index < workers.size():
			buildings[i].owner_worker = workers[index]
			if workers[index] != null:
				workers[index].log_pile = buildings[i]


static func _write_one(building: PlacedBuilding, state: GameState,
		worker_system: WorkerSystem) -> Dictionary:
	var entry := {
		"type": String(building.type.id),
		"x": building.grid_position.x,
		"y": building.grid_position.y,
		"rotation": building.rotation_degrees,
		"site": building.is_under_construction(),
		"progress": building.construction.progress if building.construction != null else 0.0,
		"paused": building.construction != null and building.construction.paused,
		"build_first": building.is_first_in_line(),
		"planned": building.is_planned(),
		"storage": _write_storage(building.storage),
		"has_custom_work_area": building.has_custom_work_area,
		"work_area": [building.work_area.position.x, building.work_area.position.y, building.work_area.size.x, building.work_area.size.y],
		"owner_worker": -1,
		"name": building.display_name,
		"upgrade": building.upgrade_of != null,
		"move_of": state.buildings.find(building.move_of) if building.move_of != null else -1,
		"cold": building.is_cold,
		"work_paused": building.work_paused,
		"status": building.own_status(),
		"stop_reason": building.stop_reason,
		"flames": building.flames,
		"fire_damage": building.fire_damage,
	}
	if building.construction != null and building.upgrade_of == null and building.move_of == null \
			and building.construction.cost() != building.type.cost:
		entry["cost"] = write_goods(building.construction.cost())
	if building.making != null:
		entry["making"] = String(building.making.id)
	if building.closed_places > 0:
		entry["closed_places"] = building.closed_places
	if building.construction != null and building.construction.builder_choice > 0:
		entry["builders"] = building.construction.builder_choice
	if not building.past.is_empty():
		entry["past"] = building.past.duplicate(true)
	if building.candle_days > 0:
		entry["candle_days"] = building.candle_days
	if not building.made.is_empty():
		entry["made"] = write_goods(building.made)
		entry["made_since"] = building.made_since
	if building.lesson != null:
		entry["lesson"] = String(building.lesson.id)
	if building.crop != null:
		entry["crop"] = String(building.crop.id)
	if not building.rotation.is_empty():
		entry["crop_rotation"] = building.rotation.map(func(crop: CropDef) -> String: return String(crop.id))
	if building.hours_length != 0:
		entry["hours_length"] = building.hours_length
	if building.hours_shift != 0:
		entry["hours_shift"] = building.hours_shift
	if building.fields_resting:
		entry["fields_resting"] = true
	if not building.storage.refused().is_empty():
		entry["refused"] = building.storage.refused().map(func(resource: ResourceDef) -> String: return String(resource.id))
	if building.herd != null:
		entry["herd"] = building.herd.to_dictionary()
	if building.owner_worker != null and worker_system != null:
		entry["owner_worker"] = worker_system.workers.find(building.owner_worker)
	return entry


## True if the entry had a name and it was applied.
static func _apply_past(building: PlacedBuilding, entry: Dictionary) -> void:
	for past: Dictionary in entry.get("past", []):
		building.past.append({"id": int(past.get("id", 0)), "name": str(past.get("name", "")),
				"from": int(past.get("from", 0)), "to": int(past.get("to", 0)),
				"born": bool(past.get("born", false)), "end": str(past.get("end", ""))})


static func _apply_name(building: PlacedBuilding, entry: Dictionary) -> bool:
	var saved := String(entry.get("name", ""))
	if saved.is_empty() or SaveContext.RENAMED_BUILDINGS.has(StringName(str(entry.get("type", "")))):
		return false
	building.display_name = saved
	return true


static func _write_storage(storage: BuildingStorage) -> Dictionary:
	var result := {}
	for resource in storage.resources_inside():
		result[String(resource.id)] = storage.get_amount(resource)
	return result


## `earlier` holds the buildings restored so far (a move site points at one of them).
static func _apply_one(entry: Dictionary, state: GameState, ctx: SaveContext,
		earlier: Array[PlacedBuilding]) -> PlacedBuilding:
	var type := ctx.find_building(StringName(str(entry.get("type", ""))))
	if type == null:
		return null
	var cell := Vector2i(int(entry.get("x", 0)), int(entry.get("y", 0)))
	var facing: Variant = entry.get("rotation", 0)
	var rotation := 0 if facing is Array else int(facing)   # an Array: see "crop_rotation"
	var goods := read_goods(entry.get("storage", {}), ctx)
	var building: PlacedBuilding
	if type.is_pile and not bool(entry.get("site", false)):
		building = state.add_pile(type, cell, rotation, goods)
	elif bool(entry.get("site", false)):
		var moved := int(entry.get("move_of", -1))
		if moved >= 0:
			var from: PlacedBuilding = earlier[moved] if moved < earlier.size() else null
			if from == null or from.type != type or from.is_under_construction() \
					or from.move_site != null or from.upgrade_site != null:
				return null
			building = state.add_move_site(from, cell, rotation)
		elif bool(entry.get("upgrade", false)):
			# The building under it comes earlier in the list, so it already exists.
			var base := state.building_at(cell)
			if not state.can_upgrade(base) or base.type.upgrade_to != type:
				return null
			building = state.add_upgrade_site(base)
		else:
			building = state.add_construction_site(type, cell, rotation, bool(entry.get("planned", false)),
					read_goods(entry.get("cost", {}), ctx))
		building.construction.progress = float(entry.get("progress", 0.0))
		building.construction.paused = bool(entry.get("paused", false))
		building.construction.build_first = bool(entry.get("build_first", false))
		building.construction.builder_choice = maxi(int(entry.get("builders", 0)), 0)
		_fill(building.storage, goods)
	else:
		building = state.add_building(type, cell, rotation)
		_fill(building.storage, goods)
	building.made = read_goods(entry.get("made", {}), ctx)
	building.made_since = int(entry.get("made_since", 0))
	if building.type.lesson_skills != null:
		building.lesson = building.type.lesson_skills.find(StringName(str(entry.get("lesson", ""))))
	building.crop = ctx.find_crop(StringName(str(entry.get("crop", ""))))
	building.rotation.clear()
	for id: Variant in entry.get("crop_rotation", facing if facing is Array else []):
		var crop := ctx.find_crop(StringName(str(id)))
		if crop != null:
			building.rotation.append(crop)
	building.hours_length = clampi(int(entry.get("hours_length", 0)), -1, 1)
	building.hours_shift = clampi(int(entry.get("hours_shift", 0)), -1, 1)
	building.fields_resting = bool(entry.get("fields_resting", false))
	_apply_refused(building, entry, ctx)
	building.is_cold = bool(entry.get("cold", false))
	building.candle_days = maxi(int(entry.get("candle_days", 0)), 0)
	building.work_paused = bool(entry.get("work_paused", false))
	for good in building.type.outputs():
		if String(good.id) == str(entry.get("making", "")) and good != building.type.output:
			building.making = good
	building.set_status(str(entry.get("status", "")))
	building.set_stop_reason(str(entry.get("stop_reason", "")))
	building.closed_places = clampi(int(entry.get("closed_places", 0)), 0, building.type.worker_slots)
	building.flames = clampf(float(entry.get("flames", 0.0)), 0.0, 1.0)
	building.fire_damage = clampf(float(entry.get("fire_damage", 0.0)), 0.0, 1.0)
	if building.herd != null and entry.get("herd") is Dictionary:
		building.herd.read(entry["herd"])
	_apply_work_area(building, entry)
	return building


static func write_goods(goods: Dictionary[ResourceDef, int]) -> Dictionary:
	var result := {}
	for resource in goods:
		result[String(resource.id)] = goods[resource]
	return result


static func read_goods(raw: Variant, ctx: SaveContext) -> Dictionary[ResourceDef, int]:
	var goods: Dictionary[ResourceDef, int] = {}
	if not raw is Dictionary:
		return goods
	for key in raw:
		var resource := ctx.find_resource(StringName(str(key)))
		var amount := int(raw[key])
		if resource != null and amount > 0:
			goods[resource] = amount
	return goods


static func _apply_refused(building: PlacedBuilding, entry: Dictionary, ctx: SaveContext) -> void:
	var raw: Variant = entry.get("refused", [])
	if not raw is Array:
		return
	for id in raw:
		var resource := ctx.find_resource(StringName(str(id)))
		if resource != null:
			building.storage.set_accepted(resource, false)


static func _fill(storage: BuildingStorage, goods: Dictionary[ResourceDef, int]) -> void:
	for resource in goods:
		storage.put_back(resource, goods[resource])


static func _apply_work_area(building: PlacedBuilding, entry: Dictionary) -> void:
	if not bool(entry.get("has_custom_work_area", false)):
		return
	var a: Array = entry.get("work_area", [0, 0, 0, 0])
	if a.size() < 4:
		return
	building.set_work_area(Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3])))
