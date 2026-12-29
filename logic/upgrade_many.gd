class_name UpgradeMany
extends RefCounted
## Which of the buildings caught by the upgrade tool get upgraded: the nearest to where the
## drag started go first, while the goods last (a cheaper one further on still goes if it fits).


## {"go": [PlacedBuilding], "cost": {resource: amount}, "goods": int, "research": int,
## "busy": int}. Buildings with no next tier are not counted at all.
static func split(state: GameState, caught: Array[PlacedBuilding], from: Vector2) -> Dictionary:
	var targets: Array[PlacedBuilding] = []
	for building in caught:
		if building.type.upgrade_to != null:
			targets.append(building)
	targets.sort_custom(func(a: PlacedBuilding, b: PlacedBuilding) -> bool:
		return from.distance_squared_to(a.footprint_centre()) < from.distance_squared_to(b.footprint_centre()))
	var go: Array[PlacedBuilding] = []
	var cost: Dictionary[ResourceDef, int] = {}
	var result := {"go": go, "cost": cost, "goods": 0, "research": 0, "busy": 0}
	for building in targets:
		if state.research.lock_for(building.type.upgrade_to) != null:
			result["research"] += 1
		elif not state.can_upgrade(building):
			result["busy"] += 1
		else:
			var total := cost.duplicate()
			for resource in building.type.upgrade_to.cost:
				total[resource] = total.get(resource, 0) + building.type.upgrade_to.cost[resource]
			if state.stockpile.can_afford(total):
				cost.assign(total)
				go.append(building)
			else:
				result["goods"] += 1
	return result


## "Left out: 2 need goods, 1 needs research" ("" if nothing was left out).
static func left_out_text(plan: Dictionary) -> String:
	var parts: PackedStringArray = []
	var goods: int = plan["goods"]
	var research: int = plan["research"]
	var busy: int = plan["busy"]
	if goods > 0:
		parts.append("%d %s goods" % [goods, "needs" if goods == 1 else "need"])
	if research > 0:
		parts.append("%d %s research" % [research, "needs" if research == 1 else "need"])
	if busy > 0:
		parts.append("%d not ready" % busy)
	return "Left out: %s" % ", ".join(parts) if not parts.is_empty() else ""
