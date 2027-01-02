class_name BuildingTooltipText
extends RefCounted
## The lines of the tooltip over a building: name, what it is doing, people and stock.

## Goods listed before the rest becomes "and N more".
const MAX_GOODS := 5


static func lines(state: GameState, system: WorkerSystem, building: PlacedBuilding) -> PackedStringArray:
	var result: PackedStringArray = [building.display_name]
	if building.is_under_construction():
		result.append("Planned" if building.is_planned() else "Construction site")
		return result
	if building.status != "":
		result.append(building.status)
	if building.needs_repair():
		result.append("Damaged")
	var type := building.type
	if type.worker_slots > 0:
		result.append("Workers %d of %d" % [state.assigned_workers(building).size(), building.worker_places()])
	if type.is_house():
		var residents := system.workers.filter(func(worker: Worker) -> bool: return worker.home == building)
		result.append("Residents %d of %d" % [residents.size(), type.beds()])
	result.append_array(_stock(building))
	return result


static func _stock(building: PlacedBuilding) -> PackedStringArray:
	var wanted: Array[ResourceDef] = []
	if building.output() != null:
		wanted.append(building.output())
	if building.recipe() != null:
		wanted.append_array(building.recipe().inputs.keys())
	var result: PackedStringArray = []
	var more := 0
	for good: ResourceDef in QualityGoods.with_variants(building.type.storage.keys()):
		var amount := building.storage.get_amount(good)
		if amount == 0 and good not in wanted:
			continue
		if result.size() >= MAX_GOODS:
			more += 1
		else:
			result.append("%d / %d %s" % [amount, building.storage.capacity_of(good), good.display_name.to_lower()])
	if more > 0:
		result.append("and %d more" % more)
	return result
