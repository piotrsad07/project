class_name Spoilage
extends RefCounted
## Once a day some of the stored food rots. Cold stores and a cat slow it down, salt saves
## meat and fish.


## The share of food that rots today.
static func rate(state: GameState, def: LifeDef) -> float:
	var result := def.spoil_per_day
	var counted: Array[BuildingDef] = []   # each kind of cold store helps once
	for building in state.buildings:
		if building.type.food_rot_multiplier < 1.0 and not building.is_under_construction() and not counted.has(building.type):
			counted.append(building.type)
			result *= building.type.food_rot_multiplier
	if state.life.cats > 0:
		result *= def.cat_spoil_multiplier
	return result


static func on_new_day(state: GameState, def: LifeDef) -> void:
	var share := rate(state, def)
	var salted := 0   # food the salt already opened today can still save
	for building in state.buildings:
		if not building.is_warehouse():
			continue
		for resource in building.storage.resources_inside():
			if resource.food_value > 0.0:
				var rotten := int(building.storage.available_to_take(resource) * share)
				if resource.can_be_salted and def.salt != null:
					salted += _use_salt(state, def, rotten - salted)
					var saved := mini(rotten, salted)
					salted -= saved
					rotten -= saved
				state.ledger.record(DailyLedger.ROTTED, resource, building.storage.remove_available(resource, rotten))


## Takes the salt needed to save `food` units (as far as the stores have it) and returns how
## many units that salt covers.
static func _use_salt(state: GameState, def: LifeDef, food: int) -> int:
	var units := mini(ceili(maxi(food, 0) / float(def.food_per_salt)), state.stockpile.total(def.salt))
	if units <= 0 or not state.stockpile.spend({def.salt: units} as Dictionary[ResourceDef, int]):
		return 0
	state.ledger.record(DailyLedger.USED, def.salt, units)
	return units * def.food_per_salt
