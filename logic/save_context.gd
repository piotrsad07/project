class_name SaveContext
extends RefCounted
## Everything the save/load code needs to turn ids back into definitions.
## Main builds one from its exports.

var building_catalog: BuildingCatalog
var resource_catalog: ResourceCatalog
var road_catalog: RoadCatalog
var unit_catalog: UnitCatalog
var terrain_catalog: TerrainCatalog
var path_wear_def: PathWearDef
var game_rules: GameRulesDef
var clock_def: GameClockDef
var hunger_def: HungerDef
var crop_catalog: CropCatalog


func find_building(id: StringName) -> BuildingDef:
	if building_catalog == null:
		return null
	return building_catalog.find(id)


func find_resource(id: StringName) -> ResourceDef:
	if resource_catalog == null:
		return null
	return resource_catalog.find(id)


func find_road(id: StringName) -> RoadDef:
	if road_catalog == null:
		return null
	return road_catalog.find(id)


func find_crop(id: StringName) -> CropDef:
	if crop_catalog == null:
		return null
	return crop_catalog.find(id)


func find_unit(id: StringName) -> UnitDef:
	if unit_catalog == null:
		return null
	return unit_catalog.find(id)
