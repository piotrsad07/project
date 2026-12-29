class_name SaveContext
extends RefCounted
## Everything the save/load code needs to turn ids back into definitions.
## Main builds one from its exports.

## Building ids that old saves use for what is now another building.
const RENAMED_BUILDINGS: Dictionary[StringName, StringName] = {&"clay_pit": &"pit", &"sand_pit": &"pit"}
## The same for goods: today's Superior has the numbers the old "fine" goods had.
const RENAMED_RESOURCES: Dictionary[StringName, StringName] = {
		&"fine_tools": &"tools_superior", &"fine_clothes": &"clothes_superior"}

var building_catalog: BuildingCatalog
var resource_catalog: ResourceCatalog
var road_catalog: RoadCatalog
var unit_catalog: UnitCatalog
var terrain_catalog: TerrainCatalog
var path_wear_def: PathWearDef
var game_rules: GameRulesDef
var clock_def: GameClockDef
var hunger_def: HungerDef
var daily_routine_def: DailyRoutineDef
var social_def: SocialDef
var warmth_def: WarmthDef
var crop_catalog: CropCatalog
var letter_catalog: LetterCatalog


func find_building(id: StringName) -> BuildingDef:
	if building_catalog == null:
		return null
	return building_catalog.find(RENAMED_BUILDINGS.get(id, id))


func find_resource(id: StringName) -> ResourceDef:
	if resource_catalog == null:
		return null
	return resource_catalog.find(RENAMED_RESOURCES.get(id, id))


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
var research_catalog: ResearchCatalog
var rank_catalog: RankCatalog
