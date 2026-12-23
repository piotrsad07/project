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
