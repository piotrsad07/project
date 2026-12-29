class_name ProducedGoods
extends RefCounted
## Counts the goods a building made this season and a settler made in their life. No nodes.

const NOTHING_TEXT := "nothing yet"


## The first day of the current season, which names that season.
static func season_start(clock: GameClock) -> int:
	return clock.day() - clock.day_in_season() + 1


## Adds goods to the building's season count and the settler's life count; either may be null.
static func record(state: GameState, building: PlacedBuilding, worker: Worker, resource: ResourceDef, amount: int) -> void:
	if amount <= 0:
		return
	if building != null:
		var start := season_start(state.clock)
		if building.made_since != start:
			building.made.clear()
			building.made_since = start
		building.made[resource] = building.made.get(resource, 0) + amount
	if worker != null:
		worker.made[resource] = worker.made.get(resource, 0) + amount


static func this_season(building: PlacedBuilding, clock: GameClock) -> Dictionary[ResourceDef, int]:
	if building.made_since != season_start(clock):
		return {}
	return building.made


static func total(goods: Dictionary[ResourceDef, int]) -> int:
	var sum := 0
	for resource in goods:
		sum += goods[resource]
	return sum


## "310 wheat, 45 bread", the most first; NOTHING_TEXT when empty.
static func text(goods: Dictionary[ResourceDef, int]) -> String:
	var kinds := goods.keys()
	kinds.sort_custom(func(a: ResourceDef, b: ResourceDef) -> bool:
		if goods[a] != goods[b]:
			return goods[a] > goods[b]
		return a.display_name < b.display_name)
	var parts: PackedStringArray = []
	for resource: ResourceDef in kinds:
		parts.append("%d %s" % [goods[resource], resource.display_name.to_lower()])
	return NOTHING_TEXT if parts.is_empty() else ", ".join(parts)
