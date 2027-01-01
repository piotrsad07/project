extends SceneTree
## Checks every definition file (resources, buildings, units, terrain, roads) and that new resources need no code.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_definitions.gd

var _failures: int = 0
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


func _initialize() -> void:
	var resources := _load_all("res://data/resources")
	var buildings := _load_all("res://data/buildings")
	var units := _load_all("res://data/units")
	_test_resources(resources)
	_test_buildings(buildings)
	_test_units(units)
	_test_professions(_load_all("res://data/professions"))
	_test_terrain()
	_test_path_wear()
	_test_game_clock()
	_test_roads(_load_all("res://data/roads"))
	_test_crops()
	_test_hud_banners()
	_test_build_menu()
	_test_new_resource_needs_no_code()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _load_all(folder: String) -> Array[Resource]:
	var result: Array[Resource] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			result.append(load(folder.path_join(file)))
	return result


func _test_resources(resources: Array[Resource]) -> void:
	_check(resources.size() >= 3, "found the resource files (%d)" % resources.size())
	var ids: Array[StringName] = []
	for resource in resources:
		var def := resource as ResourceDef
		_check(def != null and def.id != &"" and def.display_name != "", "resource has an id and a name")
		_check(not def.id in ids, "resource id '%s' is unique" % def.id)
		ids.append(def.id)
		_check(def in _catalog.resources, "resource '%s' is listed in the catalog" % def.id)
	var plain := _catalog.resources.filter(func(def: ResourceDef) -> bool: return def.base == null)
	_check(plain.size() == resources.size(), "catalog lists exactly the resource files")
	_check(_catalog.find(&"wood") != null and _catalog.find(&"nothing") == null, "catalog.find works")
	_test_resource_icons_and_pins()


func _test_resource_icons_and_pins() -> void:
	var pinned: Array[StringName] = []
	for def in _catalog.resources:
		_check(def.icon != null, "resource '%s' has an icon" % def.id)
		if def.pinned_by_default:
			pinned.append(def.id)
	_check(pinned.size() == 3 and &"wood" in pinned and &"stone" in pinned and &"berries" in pinned, "exactly wood, stone and berries are pinned by default (%s)" % [pinned])


func _test_buildings(buildings: Array[Resource]) -> void:
	_check(buildings.size() >= 4, "found the building files (%d)" % buildings.size())
	var ids: Array[StringName] = []
	for resource in buildings:
		var def := resource as BuildingDef
		_check(def != null, "building file is a BuildingDef")
		var label := "building '%s'" % def.id
		_check(def.id != &"" and def.display_name != "" and not def.id in ids, label + " has a unique id and a name")
		ids.append(def.id)
		_check(def.footprint.x >= 1 and def.footprint.y >= 1, label + " footprint is at least 1x1")
		_check(def.build_time_seconds >= 0.0, label + " build time is not negative")
		_check_amounts(def.cost, label + " cost")
		_check_amounts(def.storage, label + " storage")
		if def.output != null:
			_check(def.output in _catalog.resources, label + " gives out a known resource")
			_check(def.can_hold_output(), label + " can store its own output")
		for extra in def.extra_outputs:
			_check(extra in _catalog.resources and def.storage.get(extra, 0) > 0, label + " can store its extra output")
		if def.production != null:
			_check(def.output != null, label + " has an output for its production")
			_check(def.production.amount > 0 and def.production.interval_seconds > 0.0, label + " production amount and interval are above zero")
		if def.work is ChopTreesWork:
			_check(def.output != null and def.production == null, label + " gets its output from trees, not a timer")
			_check(def.work_radius > 0 and def.worker_slots > 0, label + " chops trees within a work radius, with worker slots")
		if def.work_radius > 0:
			_check(def.max_work_distance >= def.work_radius, label + " lets the work area reach at least its default radius")
	_check(ids.has(&"house") and ids.has(&"woodcutter") and ids.has(&"storehouse"), "house, woodcutter and storehouse exist")
	var cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
	_check(cutter.output == _catalog.find(&"wood"), "woodcutter gives out wood")
	_check(cutter.work is ChopTreesWork and cutter.production == null, "woodcutter chops trees (its work behaviour) instead of making wood on a timer")
	var trees: TerrainDef = load("res://data/terrain/trees.tres")
	_check(not trees.walkable and trees.tree != null, "trees are solid and choppable")
	_check(trees.tree.yields == _catalog.find(&"wood") and trees.tree.wood_amount > 0 and trees.tree.chop_time_seconds > 0.0, "a tree gives wood and takes time to chop")
	_check(trees.tree.pile_type != null and trees.tree.pile_type.is_pile and not trees.tree.pile_type.solid, "logs lie in a walk-over pile")
	var stump: TerrainDef = (load("res://data/terrain_catalog.tres") as TerrainCatalog).find(trees.tree.stump_tile)
	_check(stump != null and stump.walkable, "the stump left behind is walkable")
	var store: BuildingDef = load("res://data/buildings/storehouse.tres")
	_check(not store.storage.is_empty(), "storehouse stores something")
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var worker_unit: UnitDef = load("res://data/units/worker.tres")
	_check(house.is_house() and house.adult_beds == 2 and house.child_beds == 1, "the house has 2 adult beds and 1 child bed")
	_check(worker_unit.adult_age == 16 and worker_unit.carry_capacity == 10, "settlers are adults from 16 and carry 10")
	_check((load("res://data/start_settings.tres") as StartSettings).starting_workers == 4, "the game starts with 4 settlers")
	_check(cutter.storage.get(_catalog.find(&"wood"), 0) > 0, "the woodcutter has room for its wood")
	_check(cutter.worker_slots == 2, "the woodcutter has 2 worker slots")
	_check(cutter.required_profession != null and cutter.required_profession.id == &"woodcutter", "the woodcutter needs woodcutters")
	for resource in buildings:
		var def := resource as BuildingDef
		_check(def.worker_slots >= 0, "building '%s' worker slots are not negative" % def.id)
		if def.worker_slots > 0:
			_check(def.required_profession != null, "building '%s' with slots names a profession" % def.id)


func _test_professions(professions: Array[Resource]) -> void:
	_check(professions.size() >= 2, "found the profession files (%d)" % professions.size())
	var ids: Array[StringName] = []
	for resource in professions:
		var def := resource as ProfessionDef
		_check(def != null and def.id != &"" and def.display_name != "" and not def.id in ids, "profession has a unique id and a name")
		ids.append(def.id)
	_check(ids.has(&"hauler") and ids.has(&"woodcutter"), "hauler and woodcutter professions exist")
	var catalog: ProfessionCatalog = load("res://data/profession_catalog.tres")
	for resource in professions:
		_check(resource in catalog.professions, "profession '%s' is listed in the profession catalog" % (resource as ProfessionDef).id)
	_check(catalog.professions.size() == professions.size(), "the profession catalog lists exactly the profession files")
	_check(catalog.find(&"woodcutter") != null and catalog.find(&"nothing") == null, "profession catalog.find works")
	var buildings := _load_all("res://data/buildings")
	var building_catalog: BuildingCatalog = load("res://data/building_catalog.tres")
	for resource in buildings:
		var def := resource as BuildingDef
		_check(def in building_catalog.buildings, "building '%s' is listed in the building catalog" % def.id)
		if def.required_profession != null:
			_check(def.required_profession in catalog.professions, "building '%s' needs a profession from the catalog" % def.id)
	_check(building_catalog.buildings.size() == buildings.size(), "the building catalog lists exactly the building files")
	_check(building_catalog.find(&"woodcutter") != null and building_catalog.find(&"nothing") == null, "building catalog.find works")
	var cutter := building_catalog.find(&"woodcutter")
	var forester := building_catalog.find(&"forester")
	var hut := building_catalog.find(&"forager_hut")
	var farm := building_catalog.find(&"farmhouse")
	var workshop := building_catalog.find(&"workshop")
	var orchard := building_catalog.find(&"orchard")
	var expected := [cutter, forester, hut, farm, workshop, building_catalog.find(&"storehouse"), building_catalog.find(&"quarry"), building_catalog.find(&"pit"), building_catalog.find(&"mine_shaft"), building_catalog.find(&"sawmill"), building_catalog.find(&"mill"), building_catalog.find(&"bakery"), building_catalog.find(&"brickworks"), building_catalog.find(&"glassworks"), building_catalog.find(&"stonemason_yard"), building_catalog.find(&"charcoal_kiln"), building_catalog.find(&"large_storehouse"), building_catalog.find(&"scholars_hut"), building_catalog.find(&"fisher_hut"), building_catalog.find(&"hunter_lodge"), building_catalog.find(&"bard_stage"), building_catalog.find(&"healers_hut"), building_catalog.find(&"smithy"), building_catalog.find(&"chicken_coop"), building_catalog.find(&"sheep_pen"), building_catalog.find(&"cow_pen"), building_catalog.find(&"weaver"), building_catalog.find(&"tailor"), building_catalog.find(&"apiary"), building_catalog.find(&"chandler"), building_catalog.find(&"salt_pan"), building_catalog.find(&"brewery"), orchard, building_catalog.find(&"watermill"), building_catalog.find(&"windmill"), building_catalog.find(&"fish_pond"), building_catalog.find(&"dye_shed"), building_catalog.find(&"school"), building_catalog.find(&"lockup"), building_catalog.find(&"barracks")]
	var big_cutter := building_catalog.find(&"lumber_camp")
	var big_farm := building_catalog.find(&"large_farmhouse")
	expected.append_array([big_cutter, big_farm, building_catalog.find(&"large_quarry"), building_catalog.find(&"large_sawmill")])
	var found := building_catalog.workplaces()
	_check(not expected.has(null) and found.size() == expected.size() and expected.all(func(b: BuildingDef) -> bool: return found.has(b)), "the woodcutter, forester, forager hut, farmhouse, builder's workshop, storehouse, quarry and the pit, the mine shaft, the scholar's hut the seven workshops, the weaver, the tailor, the apiary, the chandler, the salt pan, the brewery, the dye shed, the healer's hut, the orchard, the Lockup, the barracks and the upgraded workplaces are the workplaces")
	_check(building_catalog.workplaces_for(catalog.find(&"farmer")) == [farm, orchard, big_farm], "farmers work at the farmhouses and the orchard")
	_check(building_catalog.workplaces_for(catalog.find(&"forager")) == [hut], "foragers work at the forager hut")
	_check(building_catalog.workplaces_for(catalog.find(&"forester")) == [forester], "foresters work at the forester")
	_check(building_catalog.workplaces_for(catalog.find(&"woodcutter")) == [cutter, big_cutter], "woodcutters work at the woodcutter and the lumber camp")
	_check(building_catalog.workplaces_for(catalog.find(&"hauler")) == [building_catalog.find(&"storehouse"), building_catalog.find(&"large_storehouse")], "haulers work at the storehouses")
	_check(building_catalog.workplaces_for(catalog.find(&"builder")) == [workshop], "builders work at the builder's workshop")
	for resource in _load_all("res://data/units"):
		var unit := resource as UnitDef
		_check(unit.default_profession == null or unit.default_profession in catalog.professions, "unit '%s' default profession is in the catalog" % unit.id)
	var worker: UnitDef = load("res://data/units/worker.tres")
	_check(worker.default_profession != null and worker.default_profession.id == &"hauler", "workers are haulers by default")
	_check(worker.name_list != null and worker.name_list.names.size() >= 20, "workers have a pool of names")


func _test_units(units: Array[Resource]) -> void:
	_check(units.size() >= 1, "found the unit files (%d)" % units.size())
	for resource in units:
		var def := resource as UnitDef
		_check(def != null and def.id != &"" and def.display_name != "", "unit has an id and a name")
		_check(def.footprint.x >= 1 and def.footprint.y >= 1, "unit '%s' footprint is at least 1x1" % def.id)
		_check(def.train_time_seconds >= 0.0 and def.move_speed > 0.0, "unit '%s' times and speed are valid" % def.id)
		_check(def.carry_capacity > 0, "unit '%s' carry capacity is above zero" % def.id)
		_check(def.turn_speed > 0.0, "unit '%s' turn speed is above zero" % def.id)
		_check(def.corner_radius >= 0.0 and def.corner_radius <= 1.0, "unit '%s' corner radius is between 0 and 1 tile" % def.id)
		_check_amounts(def.cost, "unit '%s' cost" % def.id)


## A cost / storage list: every resource is in the catalog and every amount is above zero.
func _check_amounts(amounts: Dictionary[ResourceDef, int], label: String) -> void:
	for resource in amounts:
		_check(resource in _catalog.resources, label + ": '%s' is in the catalog" % resource.id)
		_check(amounts[resource] > 0, label + ": amount of '%s' is above zero" % resource.id)


## Every tile kind has exactly one terrain definition, with sensible movement rules.
func _test_terrain() -> void:
	var catalog: TerrainCatalog = load("res://data/terrain_catalog.tres")
	var files := _load_all("res://data/terrain")
	_check(catalog.terrains.size() == files.size(), "terrain catalog lists exactly the terrain files")
	for tile: MapData.Tile in MapData.Tile.values():
		var def := catalog.find(tile)
		_check(def != null and def.display_name != "", "terrain for tile %d exists and has a name" % tile)
		if def != null:
			_check(def.speed_multiplier > 0.0, "terrain '%s' speed multiplier is above zero" % def.display_name)
	_check(not catalog.find(MapData.Tile.BERRY_BUSH).walkable and not catalog.find(MapData.Tile.BERRY_BUSH_EMPTY).walkable, "bushes are solid")
	_check(catalog.find(MapData.Tile.BERRY_BUSH).bush != null and catalog.find(MapData.Tile.BERRY_BUSH_EMPTY).bush == null, "only the full bush can be picked")
	_check(catalog.find(MapData.Tile.GRASS).walkable, "grass is walkable")
	_check(catalog.find(MapData.Tile.GRASS).speed_multiplier == 1.0, "grass speed is exactly 1.0")
	_check(not catalog.find(MapData.Tile.WATER).walkable, "water is solid")


func _test_roads(roads: Array[Resource]) -> void:
	_check(roads.size() >= 1, "found the road files (%d)" % roads.size())
	var dirt: RoadDef = load("res://data/roads/dirt_road.tres")
	_check(is_equal_approx(dirt.speed_multiplier, 1.12), "dirt road speed multiplier is 1.12 (12% faster)")
	var grass: TerrainDef = (load("res://data/terrain_catalog.tres") as TerrainCatalog).find(MapData.Tile.GRASS)
	for resource in roads:
		var def := resource as RoadDef
		_check(def != null and def.id != &"" and def.display_name != "", "road has an id and a name")
		_check(def.speed_multiplier > 0.0, "road '%s' speed multiplier is above zero" % def.id)
		if not def.on_water and not def.carries_water:   # bridge and ferry cross water, a ditch is slow
			_check(def.speed_multiplier > grass.speed_multiplier, "road '%s' is faster than grass" % def.id)
		_check(is_equal_approx(def.weight(), 1.0 / def.speed_multiplier), "road '%s' weight is 1 / speed multiplier" % def.id)
		_check_amounts(def.cost, "road '%s' cost" % def.id)


## Makes a brand-new resource ("gold") in memory and uses it with the existing code.
func _test_new_resource_needs_no_code() -> void:
	var gold := ResourceDef.new()
	gold.id = &"gold"
	gold.display_name = "Gold"
	var mint := BuildingDef.new()
	mint.id = &"mint"
	mint.display_name = "Mint"
	mint.cost = {gold: 25}
	var state := StateFactory.with_goods(MapData.new(6, 6), {gold: 30})
	_check(state.can_afford(mint), "new resource: can afford with 30 gold")
	_check(state.execute(PlaceBuildingCommand.new(mint, Vector2i(1, 1))), "new resource: building placed")
	_check(state.stockpile.total(gold) == 5, "new resource: cost of 25 gold was paid")
	_check(not state.execute(PlaceBuildingCommand.new(mint, Vector2i(3, 3))), "new resource: second mint is too expensive")
	_check(StockpileService.describe(mint.cost) == "25 gold", "new resource: cost text says '25 gold'")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1


## Wheat, the crop catalog, the farmer and the farmhouse.
func _test_crops() -> void:
	var wheat_res := _catalog.find(&"wheat")
	_check(wheat_res != null and is_equal_approx(wheat_res.food_value, 1.0), "wheat is in the resource catalog with food value 1")
	var crops: CropCatalog = load("res://data/crop_catalog.tres")
	var wheat := crops.find(&"wheat")
	_check(wheat != null and crops.find(&"nothing") == null, "the crop catalog finds wheat")
	if wheat == null:
		return
	_check(wheat.yields == wheat_res, "wheat yields the wheat resource")
	var seasons: SeasonCatalog = (load("res://data/game_clock.tres") as GameClockDef).season_catalog
	var spring := seasons.find(&"spring")
	var summer := seasons.find(&"summer")
	var autumn := seasons.find(&"autumn")
	var winter := seasons.find(&"winter")
	_check(wheat.can_plant_in(spring) and wheat.can_plant_in(summer), "wheat can be planted in spring and summer")
	_check(not wheat.can_plant_in(autumn) and not wheat.can_plant_in(winter), "wheat cannot be planted in autumn or winter")
	_check(wheat.can_plant_in(null), "with no season wheat can be planted")
	_check(wheat.dies_in_season(winter) and not wheat.dies_in_season(autumn) and not wheat.dies_in_season(null), "wheat dies in winter only")
	var professions: ProfessionCatalog = load("res://data/profession_catalog.tres")
	_check(professions.find(&"farmer") != null, "farmer is in the profession catalog")
	var buildings: BuildingCatalog = load("res://data/building_catalog.tres")
	var farm := buildings.find(&"farmhouse")
	_check(farm != null, "the farmhouse is in the building catalog")
	if farm == null:
		return
	_check(farm.worker_slots == 2 and farm.required_profession == professions.find(&"farmer"), "the farmhouse has 2 farmer slots")
	_check(farm.max_field_distance > 0 and farm.max_field_tiles > 0, "the farmhouse can own fields")
	_check(farm.work is FarmWork, "the farmhouse work is a FarmWork")
	_check(farm.output == wheat_res, "the farmhouse outputs wheat")
	var store := buildings.find(&"storehouse")
	var berries := _catalog.find(&"berries")
	_check(store.storage.get(wheat_res, 0) > 0 and store.storage.get(wheat_res, 0) == store.storage.get(berries, -1), "the storehouse stores wheat like berries")


## The game clock definition: sensible hour, day, start and speed values.
func _test_game_clock() -> void:
	var def: GameClockDef = load("res://data/game_clock.tres")
	_check(def != null, "game clock file loads")
	_check(def.seconds_per_game_hour > 0.0, "an hour lasts some time")
	_check(def.hours_per_day >= 1, "a day has hours")
	_check(def.start_hour >= 0 and def.start_hour < def.hours_per_day, "start hour is inside the day")
	_check(def.speed_steps.has(1), "speed steps include 1x")
	var sorted_ok := true
	for i in range(def.speed_steps.size()):
		if def.speed_steps[i] <= 0 or (i > 0 and def.speed_steps[i] <= def.speed_steps[i - 1]):
			sorted_ok = false
	_check(sorted_ok, "speed steps are positive and rising")
	_check(def.max_step_seconds > 0.0, "step length is positive")


## Path wear: stages go from plain grass upward, each faster than the last but never as fast as a road.
func _test_path_wear() -> void:
	var wear: PathWearDef = load("res://data/path_wear.tres")
	_check(wear != null and wear.stages.size() >= 2, "path wear has at least two stages")
	_check(wear.stages[0].threshold == 0.0 and wear.stages[0].speed_multiplier == 1.0, "stage 0 is plain grass (0 steps, speed 1.0)")
	_check(wear.decay_per_second > 0.0, "wear fades over time")
	var best_road := 0.0
	for road in _load_all("res://data/roads"):
		best_road = maxf(best_road, (road as RoadDef).speed_multiplier)
	for i in range(1, wear.stages.size()):
		_check(wear.stages[i].threshold > wear.stages[i - 1].threshold, "stage '%s' needs more steps than the one before" % wear.stages[i].display_name)
		_check(wear.stages[i].speed_multiplier > wear.stages[i - 1].speed_multiplier, "stage '%s' is faster than the one before" % wear.stages[i].display_name)
		_check(wear.stages[i].speed_multiplier < best_road, "stage '%s' stays slower than the best road (%.2f)" % [wear.stages[i].display_name, best_road])
	_check(wear.stage_for(0.0) == 0 and wear.stage_for(14.9) == 0 and wear.stage_for(15.0) == 1 and wear.stage_for(40.0) == 2 and wear.stage_for(999.0) == 2, "stage_for picks the stage by threshold")
	_check(is_equal_approx(wear.stages[1].weight(), 1.0 / 1.04), "a stage's weight is 1 / speed_multiplier")


## The banner menu catalog: ids are unique, keys exist in the Input Map, only build has no key.
func _test_hud_banners() -> void:
	var catalog: HudBannerCatalog = load("res://data/hud_banner_catalog.tres")
	_check(catalog != null and catalog.banners.size() == 8, "the banner catalog lists 8 banners")
	var ids: Array[StringName] = []
	for def in catalog.banners:
		_check(def.id != &"" and not ids.has(def.id), "banner '%s' has a unique id" % def.id)
		ids.append(def.id)
		_check(def.display_name != "" and def.icon != null, "banner '%s' has a name and an icon" % def.id)
		_check(catalog.find(def.id) == def, "find() returns banner '%s'" % def.id)
		if def.input_action != &"":
			_check(InputMap.has_action(def.input_action), "banner '%s': action '%s' exists in the Input Map" % [def.id, def.input_action])
		elif def.id != &"build":
			_check(false, "banner '%s' has no key but only build may" % def.id)
	_check(catalog.find(&"nothing") == null, "find() of an unknown id is null")
	for def in catalog.banners:
		_check(def.enabled == (def.id in [&"build", &"jobs", &"stores", &"chronicle", &"research", &"happiness", &"trade"]), "banner '%s' enabled state" % def.id)


## Build menu: tabs, building descriptions and categories, road descriptions.
func _test_build_menu() -> void:
	var categories: BuildCategoryCatalog = load("res://data/build_category_catalog.tres")
	var ids: Array[StringName] = []
	for category in categories.categories:
		ids.append(category.id)
		_check(categories.find(category.id) == category, "find() returns category '%s'" % category.id)
		_check(category.display_name != "", "category '%s' has a name" % category.id)
	_check(ids == [&"housing", &"production", &"food", &"storage", &"roads", &"defence", &"layouts", &"upgrade", &"clear_land", &"demolish"], "the build categories are in the planned order")
	var kinds: Dictionary = {}
	for category in categories.categories:
		kinds[category.kind] = int(kinds.get(category.kind, 0)) + 1
	_check(kinds.get(BuildCategoryDef.Kind.ROADS, 0) == 1 and kinds.get(BuildCategoryDef.Kind.DEMOLISH, 0) == 1, "exactly one Roads and one Demolish category")
	_check(categories.find(&"nothing") == null, "find() of an unknown category is null")
	_check(categories.find(&"demolish").card_note != "" and categories.find(&"demolish").description != "", "the Demolish category has a card note and a description")
	var used: Dictionary = {}
	var buildings := _load_all("res://data/buildings")
	var upgrades := buildings.map(func(b: BuildingDef) -> BuildingDef: return b.upgrade_to)
	for resource in buildings:
		var def := resource as BuildingDef
		if def in upgrades:
			_check(def.build_category == null and def.description != "", "upgrade '%s' is not in the build menu and has a description" % def.id)
		elif def.build_category == null:
			_check(def.is_pile, "building '%s' without a build category is a pile" % def.id)
			_check(def.description == "", "pile '%s' has no description" % def.id)
		else:
			used[def.build_category] = true
			_check(def.description != "", "building '%s' has a description" % def.id)
			_check(categories.categories.has(def.build_category), "building '%s' is on a tab of the catalog" % def.id)
	for category in categories.categories:
		if category.kind == BuildCategoryDef.Kind.BUILDINGS:
			_check(used.has(category), "category '%s' has at least one building" % category.id)
	for resource in _load_all("res://data/roads"):
		_check((resource as RoadDef).description != "", "road '%s' has a description" % (resource as RoadDef).id)
