class_name BuildingCount
extends RefCounted
## How many buildings of one kind the player owns. Upgraded versions (a timber house is a
## house) count with the kind they grew from.


## The kind and every tier it can be upgraded into.
static func tiers(type: BuildingDef) -> Array[BuildingDef]:
	var result: Array[BuildingDef] = []
	var tier := type
	while tier != null and not tier in result:
		result.append(tier)
		tier = tier.upgrade_to
	return result


## x = finished buildings, y = ones planned or being built. Upgrade and move sites don't
## count: the building they belong to is already counted.
static func of(state: GameState, type: BuildingDef) -> Vector2i:
	var kinds := tiers(type)
	var count := Vector2i.ZERO
	for building in state.buildings:
		if not building.type in kinds or building.upgrade_of != null or building.move_of != null:
			continue
		if building.is_under_construction():
			count.y += 1
		else:
			count.x += 1
	return count


## "You have 2 (+1 unfinished)", or "" when there is none.
static func text(state: GameState, type: BuildingDef) -> String:
	var count := of(state, type)
	if count == Vector2i.ZERO:
		return ""
	var unfinished := " (+%d unfinished)" % count.y if count.y > 0 else ""
	return "You have %d%s" % [count.x, unfinished]
