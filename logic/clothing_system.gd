class_name ClothingSystem
extends RefCounted
## Dresses the grown-ups: every adult without warm clothes takes a set from the storehouses and
## piles, as soon as there is one. A set wears by one day each day. Numbers: ClothingDef.
## No nodes.


## End of a day: every set being worn has one day less left.
static func wear_day(workers: Array[Worker]) -> void:
	for worker in workers:
		if not worker.has_warm_clothes():
			continue
		worker.clothes_left -= 1
		worker.state_changed.emit()


static func dress(workers: Array[Worker], stockpile: StockpileService) -> void:
	for worker in workers:
		if not worker.needs_clothes():
			continue
		var fine := worker.clothing_def.fine_resource
		if fine != null and stockpile.spend({fine: 1} as Dictionary[ResourceDef, int]):
			worker.put_on_clothes(true)
			continue
		var cost: Dictionary[ResourceDef, int] = {worker.clothing_def.resource: 1}
		if stockpile.spend(cost):
			worker.put_on_clothes()
