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


## The best quality in store is taken first; goods kept for trade are left alone.
static func dress(workers: Array[Worker], stockpile: StockpileService, market: MarketState = null) -> void:
	var goods: Array[ResourceDef] = []
	var looked := false
	for worker in workers:
		if not worker.needs_clothes():
			continue
		if not looked:   # once a pass: this runs every tick
			looked = true
			for good in QualityGoods.best_first(worker.clothing_def.resource):
				if (market == null or not market.is_for_trade(good)) and stockpile.total(good) > 0:
					goods.append(good)
		for good in goods:
			if stockpile.spend({good: 1} as Dictionary[ResourceDef, int]):
				worker.put_on_clothes(good.tier)
				break
