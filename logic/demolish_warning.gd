class_name DemolishWarning
extends RefCounted
## The question to ask before a building is demolished. It is only asked when something would
## be disturbed: people who live or work there, stored goods, or animals. Construction sites
## give everything back, so they never ask.


## "Demolish House 2? 3 people live here." or "" when the building may go without asking.
## `residents` are the workers whose home it is (see WorkerSystem.workers_of).
static func question(state: GameState, building: PlacedBuilding, residents: Array[Worker]) -> String:
	if building == null or building.is_under_construction():
		return ""
	var lines: Array[String] = []
	_add_people(lines, residents.size(), "lives here", "live here")
	_add_people(lines, state.assigned_workers(building).size(), "works here", "work here")
	_add_goods(lines, building)
	if building.herd != null and building.herd.count > 0:
		lines.append("Its animals will be lost (%d)." % building.herd.count)
	if lines.is_empty():
		return ""
	return "Demolish %s?\n%s" % [building.display_name, "\n".join(lines)]


## The question before several buildings are demolished at once. It is always asked.
## `residents` is how many people live in them.
static func question_for_many(state: GameState, buildings: Array[PlacedBuilding], residents: int) -> String:
	var kinds: Dictionary[String, int] = {}
	var workers := 0
	var animals := 0
	var dropped: Dictionary[ResourceDef, int] = {}
	var lost: Dictionary[ResourceDef, int] = {}
	for building in buildings:
		var kind := _kind_name(building)
		kinds[kind] = kinds.get(kind, 0) + 1
		if building.is_under_construction():
			continue
		workers += state.assigned_workers(building).size()
		if building.herd != null:
			animals += building.herd.count
		_count_goods(building, dropped if building.is_warehouse() else lost)
	var counted: Array[String] = []
	for kind in kinds:
		counted.append("%s x%d" % [kind, kinds[kind]])
	var lines: Array[String] = [", ".join(counted)]
	_add_people(lines, residents, "lives there", "live there")
	_add_people(lines, workers, "works there", "work there")
	if not dropped.is_empty():
		lines.append("%s will fall on the ground." % StockpileService.describe(dropped))
	if not lost.is_empty():
		lines.append("%s will be lost." % StockpileService.describe(lost))
	if animals > 0:
		lines.append("Animals will be lost (%d)." % animals)
	lines.append("This can't be undone.")
	return "Demolish %d buildings?\n%s" % [buildings.size(), "\n".join(lines)]


static func _kind_name(building: PlacedBuilding) -> String:
	if building.move_of != null:
		return "Cancelled move"
	if building.is_under_construction():
		return "Unfinished site"
	return building.type.display_name


static func _count_goods(building: PlacedBuilding, into: Dictionary[ResourceDef, int]) -> void:
	for resource in building.storage.resources_inside():
		into[resource] = into.get(resource, 0) + building.storage.get_amount(resource)


static func _add_people(lines: Array[String], count: int, one: String, many: String) -> void:
	if count == 1:
		lines.append("1 person %s." % one)
	elif count > 1:
		lines.append("%d people %s." % [count, many])


## A warehouse drops its goods on the ground; anywhere else they are lost.
static func _add_goods(lines: Array[String], building: PlacedBuilding) -> void:
	var goods: Dictionary[ResourceDef, int] = {}
	for resource in building.storage.resources_inside():
		goods[resource] = building.storage.get_amount(resource)
	if goods.is_empty():
		return
	var fate := "fall on the ground" if building.is_warehouse() else "be lost"
	lines.append("%s inside will %s." % [StockpileService.describe(goods), fate])
