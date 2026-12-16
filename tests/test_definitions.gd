extends SceneTree
## Checks every definition file (resources, buildings, units) and that new resources need no code.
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
	_check(_catalog.resources.size() == resources.size(), "catalog lists exactly the resource files")
	_check(_catalog.find(&"wood") != null and _catalog.find(&"nothing") == null, "catalog.find works")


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
		if def.produces != null:
			_check(def.produces in _catalog.resources, label + " produces a known resource")
			_check(def.produce_amount > 0 and def.produce_interval_seconds > 0.0, label + " production amount and interval are above zero")
	_check(ids.has(&"house") and ids.has(&"woodcutter") and ids.has(&"storehouse"), "house, woodcutter and storehouse exist")
	var cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
	_check(cutter.produces == _catalog.find(&"wood"), "woodcutter produces wood")
	var store: BuildingDef = load("res://data/buildings/storehouse.tres")
	_check(not store.storage.is_empty(), "storehouse stores something")


func _test_units(units: Array[Resource]) -> void:
	_check(units.size() >= 1, "found the unit files (%d)" % units.size())
	for resource in units:
		var def := resource as UnitDef
		_check(def != null and def.id != &"" and def.display_name != "", "unit has an id and a name")
		_check(def.footprint.x >= 1 and def.footprint.y >= 1, "unit '%s' footprint is at least 1x1" % def.id)
		_check(def.train_time_seconds >= 0.0 and def.move_speed > 0.0, "unit '%s' times and speed are valid" % def.id)
		_check_amounts(def.cost, "unit '%s' cost" % def.id)


## A cost / storage list: every resource is in the catalog and every amount is above zero.
func _check_amounts(amounts: Dictionary[ResourceDef, int], label: String) -> void:
	for resource in amounts:
		_check(resource in _catalog.resources, label + ": '%s' is in the catalog" % resource.id)
		_check(amounts[resource] > 0, label + ": amount of '%s' is above zero" % resource.id)


## Makes a brand-new resource ("gold") in memory and uses it with the existing code.
func _test_new_resource_needs_no_code() -> void:
	var gold := ResourceDef.new()
	gold.id = &"gold"
	gold.display_name = "Gold"
	var mint := BuildingDef.new()
	mint.id = &"mint"
	mint.display_name = "Mint"
	mint.cost = {gold: 25}
	var state := GameState.new(MapData.new(6, 6), {gold: 30})
	_check(state.can_afford(mint), "new resource: can afford with 30 gold")
	_check(state.execute(PlaceBuildingCommand.new(mint, Vector2i(1, 1))), "new resource: building placed")
	_check(state.stock.get_amount(gold) == 5, "new resource: cost of 25 gold was paid")
	_check(not state.execute(PlaceBuildingCommand.new(mint, Vector2i(3, 3))), "new resource: second mint is too expensive")
	_check(ResourceStock.describe(mint.cost) == "25 gold", "new resource: cost text says '25 gold'")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
