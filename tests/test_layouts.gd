extends SceneTree
## Stage 13 (16-19): the stone road, upgrading many, rebuilding what burnt, saved layouts.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_layouts.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _plank: ResourceDef = load("res://data/resources/plank.tres")
var _cut_stone: ResourceDef = load("res://data/resources/cut_stone.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _timber: BuildingDef = load("res://data/buildings/timber_house.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _dirt: RoadDef = load("res://data/roads/dirt_road.tres")
var _stone: RoadDef = load("res://data/roads/stone_road.tres")


func _initialize() -> void:
	_test_stone_road()
	_test_upgrade_many()
	_test_rebuild()
	_test_layouts()
	_test_layout_book()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + message)


## A map with a storehouse at (2, 2) holding these goods.
func _make_state(goods: Dictionary) -> GameState:
	var state := GameState.new(MapData.new(40, 30))
	state.rules = load("res://data/game_rules.tres")
	var store := state.add_building(_storehouse, Vector2i(2, 2))
	for resource: ResourceDef in goods:
		store.storage.deposit(resource, goods[resource])
	return state


func _test_stone_road() -> void:
	var state := _make_state({_wood: 10, _cut_stone: 10})
	var cell := Vector2i(10, 10)
	state.execute(PlaceRoadCommand.new(_dirt, cell))
	_check(state.execute(PlaceRoadCommand.new(_stone, cell)) and state.road_at(cell) == _stone, "stone goes over dirt")
	_check(not state.execute(PlaceRoadCommand.new(_dirt, cell)), "dirt does not go over stone")
	state.execute(UndoPlacementCommand.new())
	_check(state.road_at(cell) == _dirt, "undo brings the dirt road back")
	_check(state.stockpile.total(_cut_stone) == 10, "and the stone")
	var line: Array[Vector2i] = [cell, Vector2i(11, 10)]
	state.execute(PlaceRoadLineCommand.new(_stone, line))
	_check(state.road_at(line[1]) == _stone and state.road_at(cell) == _stone, "a drag paves and lays")
	state.execute(UndoPlacementCommand.new())
	_check(state.road_at(cell) == _dirt and state.road_at(line[1]) == null, "undo of the drag")


func _test_upgrade_many() -> void:
	var state := _make_state({_plank: 40, _cut_stone: 20})
	var near := state.add_building(_house, Vector2i(10, 10))
	var far := state.add_building(_house, Vector2i(30, 10))
	var middle := state.add_building(_house, Vector2i(20, 10))
	var caught: Array[PlacedBuilding] = [far, near, middle]
	var plan := UpgradeMany.split(state, caught, Vector2(8, 10))
	_check(plan["go"] == [near, middle], "the nearest go first, while goods last")
	_check(plan["goods"] == 1, "the third needs goods")
	_check(plan["cost"].get(_plank, 0) == 40, "the cost is added up")
	_check(UpgradeMany.left_out_text(plan) == "Left out: 1 needs goods", "left out text")
	_check(UpgradeMany.split(state, [middle, far] as Array[PlacedBuilding], Vector2(31, 10))["go"] == [far, middle],
			"starting from the other side turns the order round")


func _test_rebuild() -> void:
	_check(BuildingTiers.lower(_timber) == _house and BuildingTiers.lower(_house) == _house, "one tier lower")
	var brick: BuildingDef = _timber.upgrade_to
	var full := BuildingTiers.full_cost(_timber)
	_check(BuildingTiers.lower(brick) == _timber and full.get(_wood, 0) == _house.cost[_wood]
			and full.get(_plank, 0) == _timber.cost[_plank], "full cost holds every tier")
	var state := _make_state({})
	state.burnt.append({"type": _timber, "position": Vector2i(10, 10), "rotation": 90})
	_check(state.execute(RebuildBurntCommand.new()), "rebuild")
	var site := state.building_at(Vector2i(10, 10))
	_check(site != null and site.type == _timber and site.is_planned(), "a plan, as nothing can be paid")
	_check(site != null and site.construction.cost() == full, "at the full cost")
	_check(state.burnt.is_empty(), "and it leaves the list")
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	var data: Variant = JSON.parse_string(JSON.stringify(SaveBuildingSerializer.write(state, null)))
	var loaded := GameState.new(MapData.new(40, 30))
	SaveBuildingSerializer.apply(data, loaded, ctx)
	_check(loaded.building_at(Vector2i(10, 10)).construction.cost() == full, "the cost is saved")
	state.burnt.append({"type": _house, "position": Vector2i(10, 10), "rotation": 0})
	_check(not state.execute(RebuildBurntCommand.new()), "a taken spot is refused")
	_check(state.burnt.size() == 1, "and stays on the list")
	state.add_building(_house, Vector2i(20, 20))
	state.burnt.append({"type": _house, "position": Vector2i(20, 20), "rotation": 0})
	state.burnt.pop_back()
	state.burnt.append({"type": _house, "position": Vector2i(30, 20), "rotation": 0})
	state.add_building(_house, Vector2i(30, 20))
	_check(state.burnt.size() == 1, "building by hand on a burnt spot forgets it")
	var written := SaveLoadService._write_burnt(state)
	var other := GameState.new(MapData.new(40, 30))
	SaveLoadService._read_burnt(JSON.parse_string(JSON.stringify(written)), other, ctx)
	_check(other.burnt == state.burnt, "the burnt list survives a save")


func _test_layouts() -> void:
	var state := _make_state({_wood: 200})
	state.add_building(_timber, Vector2i(10, 10))
	state.add_building(_house, Vector2i(14, 10), 90)
	state.add_road(_dirt, Vector2i(10, 14))
	var layout := Layout.capture(state, Rect2i(9, 9, 12, 8))
	_check(layout["buildings"].size() == 2 and layout["roads"].size() == 1, "captured")
	_check(layout["buildings"][0]["type"] == "house", "at the basic tier")
	_check(Layout.capture(state, Rect2i(30, 25, 3, 3)).is_empty(), "nothing there")
	var size := Layout.size(layout)
	_check(Layout.size(Layout.turned(layout, 1)) == Vector2i(size.y, size.x), "a turn swaps the size")
	_check(Layout.size(Layout.turned(layout, 4)) == size
			and str(Layout.turned(Layout.turned(layout, 1), -1)) == str(layout), "turning back gives the same")
	var turned := Layout.turned(layout, 1)
	var command := PlaceLayoutCommand.new(turned, Vector2i(25, 15))
	_check(state.execute(command) and command.placed == 2, "placed turned")
	_check(command.roads_skipped == 0, "road laid")
	_check(not state.execute(PlaceLayoutCommand.new(turned, Vector2i(25, 15))), "not on top of itself")
	var poor := _make_state({})
	var plans := PlaceLayoutCommand.new(layout, Vector2i(10, 10))
	_check(poor.execute(plans) and plans.planned == 2 and plans.roads_skipped == 1, "plans when unpaid")
	var locked := _make_state({_wood: 200})
	locked.research.catalog = load("res://data/research_catalog.tres")
	var yard: BuildingDef = load("res://data/buildings/stonemason_yard.tres")
	var with_locked := {"name": "x", "roads": [], "buildings": [
			{"type": "house", "x": 0, "y": 0, "rotation": 0}, {"type": String(yard.id), "x": 4, "y": 0, "rotation": 0}]}
	var partial := PlaceLayoutCommand.new(with_locked, Vector2i(10, 10))
	_check(locked.execute(partial) and partial.placed == 1, "the unlocked one is placed")
	_check(partial.left_out == PackedStringArray([yard.display_name]), "the locked one is named")


func _test_layout_book() -> void:
	var path := "user://test_layouts.json"
	DirAccess.remove_absolute(path)
	var book := LayoutBook.new(path)
	book.add({"name": "", "buildings": [{"type": "house", "x": 0, "y": 0, "rotation": 0}], "roads": []})
	book.add({"name": "", "buildings": [], "roads": [{"road": "dirt_road", "x": 0, "y": 0}]})
	var again := LayoutBook.new(path)
	_check(again.layouts.size() == 2 and again.find("Layout 2")["roads"].size() == 1, "read back from the file")
	_check(Layout.size(again.find("Layout 1")) == _house.footprint, "usable after JSON")
	again.remove("Layout 1")
	_check(LayoutBook.new(path).layouts.size() == 1, "removed for good")
	DirAccess.remove_absolute(path)
