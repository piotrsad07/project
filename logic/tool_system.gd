class_name ToolSystem
extends RefCounted
## Hands out new tools: every settler whose tool is worn out takes one from the storehouses and
## piles, as soon as there is one. A tool wears by one day for each day its owner holds a
## job that needs one, however much work there was. No nodes.


## End of a day: everyone in a tool job has worn their tool by one day.
static func wear_day(workers: Array[Worker]) -> void:
	for worker in workers:
		if worker.uses_tool():
			worker.tool_left = maxi(worker.tool_left - 1, 0)


## The best quality in store is taken first; goods kept for trade are left alone.
static func replace_worn(workers: Array[Worker], stockpile: StockpileService, market: MarketState = null) -> void:
	var goods: Array[ResourceDef] = []
	var looked := false
	for worker in workers:
		if not worker.has_worn_tool():
			continue
		if not looked:   # once a pass: this runs every tick
			looked = true
			for good in QualityGoods.best_first(worker.tool_def.resource):
				if (market == null or not market.is_for_trade(good)) and stockpile.total(good) > 0:
					goods.append(good)
		for good in goods:
			if stockpile.spend({good: 1} as Dictionary[ResourceDef, int]):
				worker.take_new_tool(good.tier)
				break
