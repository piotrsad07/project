class_name ResourceUses
extends RefCounted
## Who makes and who uses a resource, read from the data files. Only for showing; no rules.

const BUILDINGS: BuildingCatalog = preload("res://data/building_catalog.tres")
const CROPS: CropCatalog = preload("res://data/crop_catalog.tres")
const ROADS: RoadCatalog = preload("res://data/road_catalog.tres")
const RESEARCH: ResearchCatalog = preload("res://data/research_catalog.tres")
const ILLNESS: IllnessDef = preload("res://data/illness.tres")


## Names of the workplaces and fields that bring this resource in.
static func makers(resource: ResourceDef) -> PackedStringArray:
	var names: PackedStringArray = []
	for def in _first_tiers():
		if def.is_warehouse or def.is_pile:
			continue
		var makes := def.outputs().has(QualityGoods.base_of(resource)) or def.extra_outputs.has(resource) or def.side_goods.has(resource)
		if def.herd != null and def.herd.product == resource:
			makes = true
		if makes:
			_add(names, def.display_name)
	for crop in CROPS.crops:
		if crop.yields == resource:
			_add(names, "Fields (%s)" % crop.display_name.to_lower())
	return names


## What this resource is used for.
static func users(resource: ResourceDef, rules: GameRulesDef) -> PackedStringArray:
	var names: PackedStringArray = []
	for def in _first_tiers():
		if _is_input(def, resource) or (def.herd != null and def.herd.feed == resource):
			_add(names, def.display_name)
	for def in _first_tiers():
		if def.dishes.any(func(dish: DishDef) -> bool: return dish.ingredient == resource):
			_add(names, def.display_name)
	if rules.tavern_drink == resource:
		_add(names, "Evenings at the tavern")
	if resource.food_value > 0.0:
		_add(names, "Meals")
	if resource.heat_value > 0:
		_add(names, "Heating houses")
	if rules.tools != null and rules.tools.resource == QualityGoods.base_of(resource):
		_add(names, "Workers' tools")
	if rules.clothing != null and rules.clothing.resource == QualityGoods.base_of(resource):
		_add(names, "Clothing settlers")
	if rules.visitors != null and rules.visitors.dye == resource:
		_add(names, "Dyeing clothes and doors")
	if rules.candles != null and rules.candles.resource == resource:
		_add(names, "Lighting houses")
	if ILLNESS.remedy == resource:
		_add(names, "Treating the sick")
	if rules.life != null and rules.life.salt == resource:
		_add(names, "Salting meat and fish")
	if rules.life != null and rules.life.charter.any(func(rule: CharterRuleDef) -> bool: return rule.fuel == resource):
		_add(names, "The common pot")
	if rules.life != null and rules.life.wish_goods.has(resource):
		_add(names, "Settlers' wishes")
	if rules.merge_food == resource:
		_add(names, "Claiming land")
	var built := _first_tiers().filter(func(def: BuildingDef) -> bool: return def.cost.has(resource)).size()
	if built > 0 or ROADS.roads.any(func(road: RoadDef) -> bool: return road.cost.has(resource)):
		_add(names, "Building")
	if RESEARCH.researches.any(func(entry: ResearchDef) -> bool: return entry.cost.has(resource)):
		_add(names, "Research")
	return names


static func _is_input(def: BuildingDef, resource: ResourceDef) -> bool:
	for recipe in [def.production] + def.other_recipes:
		if recipe == null:
			continue
		for input in recipe.inputs:
			if input == resource or input.substitutes.has(resource):
				return true
	return false


## Every building type that isn't an upgraded tier of another (the sawmill, not the large one).
static func _first_tiers() -> Array[BuildingDef]:
	var upgrades := BUILDINGS.buildings.map(func(def: BuildingDef) -> BuildingDef: return def.upgrade_to)
	return BUILDINGS.buildings.filter(func(def: BuildingDef) -> bool: return not upgrades.has(def))


static func _add(names: PackedStringArray, text: String) -> void:
	if not names.has(text):
		names.append(text)
