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


static func replace_worn(workers: Array[Worker], stockpile: StockpileService) -> void:
	for worker in workers:
		if not worker.has_worn_tool():
			continue
		var fine := worker.tool_def.fine_resource
		if fine != null and stockpile.spend({fine: 1} as Dictionary[ResourceDef, int]):
			worker.take_new_tool(true)
			continue
		var cost: Dictionary[ResourceDef, int] = {worker.tool_def.resource: 1}
		if stockpile.spend(cost):
			worker.take_new_tool()
