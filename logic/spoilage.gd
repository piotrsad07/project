class_name Spoilage
extends RefCounted
## Once a day some of the stored food rots. A cellar and a cat slow it down.


## The share of food that rots today.
static func rate(state: GameState, def: LifeDef) -> float:
	var result := def.spoil_per_day
	if state.buildings.any(func(b: PlacedBuilding) -> bool: return b.type.is_cellar and not b.is_under_construction()):
		result *= def.cellar_spoil_multiplier
	if state.life.cats > 0:
		result *= def.cat_spoil_multiplier
	return result


static func on_new_day(state: GameState, def: LifeDef) -> void:
	var share := rate(state, def)
	for building in state.buildings:
		if not building.is_warehouse():
			continue
		for resource in building.storage.resources_inside():
			if resource.food_value > 0.0:
				var rotten := int(building.storage.available_to_take(resource) * share)
				state.ledger.record(DailyLedger.ROTTED, resource, building.storage.remove_available(resource, rotten))
