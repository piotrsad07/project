extends SceneTree
## The weakest link: why a good runs short (WeakestLink), how the Village needs lines name it
## and point at the building, and the "Why" line of the building panel.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_weakest_link.gd

var _failures: int = 0
var _bakery: BuildingDef = load("res://data/buildings/bakery.tres")
var _mill: BuildingDef = load("res://data/buildings/mill.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _forager: BuildingDef = load("res://data/buildings/forager_hut.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _flour: ResourceDef = load("res://data/resources/flour.tres")
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _resources: ResourceCatalog = load("res://data/resource_catalog.tres")
var _buildings: BuildingCatalog = load("res://data/building_catalog.tres")
var _researches: ResearchCatalog = load("res://data/research_catalog.tres")


class World:
	var state: GameState
	var system: WorkerSystem
	var links: WeakestLink
	var needs: VillageNeeds


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_unstaffed_mill()
	_test_two_steps_back()
	_test_nothing_built()
	_test_locked_by_research()
	_test_paused()
	_test_storehouses_full()
	_test_goods_on_the_way()
	_test_construction_site()
	_test_food_line()
	_test_closed_places()
	_test_kept_back()
	await _test_panel()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 30))
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.links = WeakestLink.new(world.state, world.system, _buildings)
	var def := (load("res://data/village_needs.tres") as VillageNeedsDef).duplicate() as VillageNeedsDef
	def.max_lines = 20
	world.needs = VillageNeeds.new()
	world.needs.setup(world.state, world.system, def, _hunger, _resources)
	world.needs.set_weakest_link(world.links)
	return world


func _staffed(world: World, type: BuildingDef, cell: Vector2i) -> PlacedBuilding:
	var building := world.state.add_building(type, cell)
	var worker := world.system.spawn_worker_at(_unit, cell + Vector2i(0, 4))
	_check(world.state.execute(AssignWorkerCommand.new(worker, building)), "%s is staffed" % type.display_name)
	return building


func _why(world: World, building: PlacedBuilding) -> String:
	var found := world.links.for_building(building)
	return "" if found == null else found.text()


func _cause_is(world: World, asker: PlacedBuilding, text: String, target: PlacedBuilding) -> void:
	var found := world.links.for_building(asker)
	_check(found != null and found.text() == text and found.building == target,
			"%s (got '%s')" % [text, _why(world, asker)])


func _line(world: World, text: String) -> VillageNeeds.Line:
	world.needs.tick(1.0)
	for line in world.needs.lines():
		if line.text == text:
			return line
	return null


func _all_texts(world: World) -> String:
	return str(world.needs.lines().map(func(line: VillageNeeds.Line) -> String: return line.text))


func _test_unstaffed_mill() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var mill := world.state.add_building(_mill, Vector2i(10, 3))
	_cause_is(world, bakery, "No flour: %s has no workers" % mill.display_name, mill)
	bakery.set_status("Needs flour")
	var line := _line(world, "No flour: %s has no workers" % mill.display_name)
	_check(line != null and line.building == mill, "the needs line points at the mill (%s)" % _all_texts(world))
	_check(_line(world, "%s: needs flour" % bakery.display_name) == null, "and replaces the plain status line")
	var second := _staffed(world, _bakery, Vector2i(17, 3))
	second.set_status("Needs flour")
	world.needs.tick(1.0)
	var same := world.needs.lines().filter(func(each: VillageNeeds.Line) -> bool: return each.text.begins_with("No flour"))
	_check(same.size() == 1, "the same cause is listed once (%s)" % _all_texts(world))


func _test_two_steps_back() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var mill := _staffed(world, _mill, Vector2i(10, 3))
	var farm := world.state.add_building(_farmhouse, Vector2i(17, 3))
	_cause_is(world, bakery, "No flour: %s has no workers" % farm.display_name, farm)
	_cause_is(world, mill, "No wheat: %s has no workers" % farm.display_name, farm)


func _test_nothing_built() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	_cause_is(world, bakery, "No flour: no Mill built", bakery)
	var unstaffed := world.state.add_building(_bakery, Vector2i(10, 3))
	_check(world.links.for_building(unstaffed) == null, "an unstaffed bakery waits for nothing")


func _test_locked_by_research() -> void:
	var world := _make_world()
	world.state.research.catalog = _researches
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	_cause_is(world, bakery, "No flour: research Milling first", bakery)


func _test_paused() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var mill := _staffed(world, _mill, Vector2i(10, 3))
	mill.work_paused = true
	_cause_is(world, bakery, "No flour: %s is paused" % mill.display_name, mill)
	bakery.work_paused = true
	_check(world.links.for_building(bakery) == null, "a paused bakery says nothing")


func _test_storehouses_full() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var mill := _staffed(world, _mill, Vector2i(10, 3))
	var store := world.state.add_building(_storehouse, Vector2i(17, 3))
	store.storage.deposit(_flour, store.storage.capacity_of(_flour))
	mill.storage.add_produced(_flour, 100)
	mill.storage.add_produced(_wheat, 5)
	# the bakery fetches the stored flour first, so take it out of reach of the trace
	store.storage.reserve_take(_flour, store.storage.get_amount(_flour))
	_cause_is(world, bakery, "No flour: storehouses are full", mill)
	store.storage.set_accepted(_flour, false)
	_cause_is(world, bakery, "No flour: no storehouse takes flour", mill)


func _test_goods_on_the_way() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var store := world.state.add_building(_storehouse, Vector2i(17, 3))
	store.storage.add_produced(_flour, 20)
	_cause_is(world, bakery, "No flour: nobody free to carry it", store)
	world.system.tick(1.0)
	_cause_is(world, bakery, "No flour: nobody free to carry it", bakery)
	world.system.spawn_worker_at(_unit, Vector2i(20, 10))
	_check(world.links.for_building(bakery) == null, "goods on the way: nothing to say (%s)" % _why(world, bakery))
	bakery.set_status("Needs flour")
	world.needs.tick(1.0)
	_check(_line(world, "%s: needs flour" % bakery.display_name) != null, "the plain status line stays (%s)" % _all_texts(world))


func _test_construction_site() -> void:
	var world := _make_world()
	var site := world.state.add_construction_site(_mill, Vector2i(3, 3))
	_cause_is(world, site, "No wood: no Woodcutter built", site)
	var cutter := world.state.add_building(_woodcutter, Vector2i(10, 3))
	_cause_is(world, site, "No wood: %s has no workers" % cutter.display_name, cutter)
	var line := _line(world, "No wood: %s has no workers" % cutter.display_name)
	_check(line != null and line.building == cutter, "a site short of materials is listed (%s)" % _all_texts(world))
	site.construction.paused = true
	_check(world.links.for_building(site) == null, "a paused site says nothing")


func _test_food_line() -> void:
	var world := _make_world()
	world.state.add_building(_storehouse, Vector2i(17, 3))
	world.system.spawn_worker_at(_unit, Vector2i(5, 15))
	var line := _line(world, "Low food: nothing makes food")
	_check(line != null and line.building == null, "no food maker at all (%s)" % _all_texts(world))
	var hut := world.state.add_building(_forager, Vector2i(3, 3))
	line = _line(world, "Low food: %s has no workers" % hut.display_name)
	_check(line != null and line.building == hut, "an unstaffed food maker (%s)" % _all_texts(world))
	var worker := world.system.spawn_worker_at(_unit, Vector2i(5, 16))
	world.state.execute(AssignWorkerCommand.new(worker, hut))
	_check(_line(world, "Food is running low") != null, "all working: the plain line (%s)" % _all_texts(world))


func _test_panel() -> void:
	var world := _make_world()
	var panel := BuildingPanel.new()
	root.add_child(panel)
	await process_frame
	panel.setup(world.state, world.system)
	panel.links = world.links
	var clicked: Array[PlacedBuilding] = []
	panel.cause_clicked.connect(func(building: PlacedBuilding) -> void: clicked.append(building))
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var mill := world.state.add_building(_mill, Vector2i(10, 3))
	panel.show_building(bakery)
	var link := panel.find_child("Why", true, false) as LinkButton
	_check(link != null and link.text == "No flour: %s has no workers" % mill.display_name, "the bakery panel links the cause")
	if link != null:
		link.pressed.emit()
	_check(clicked == ([mill] as Array[PlacedBuilding]), "pressing it asks to show the mill")
	panel.show_building(mill)
	await process_frame
	_check(panel.find_child("Why", true, false) == null, "a building that waits for nothing has no Why")
	var lonely := _staffed(world, _mill, Vector2i(17, 3))
	panel.show_building(lonely)
	await process_frame
	var label := panel.find_child("Why", true, false)
	_check(label is Label and (label as Label).text == "No wheat: no Farmhouse built", "its own cause is plain text (%s)" % str(label))
	panel.queue_free()


func _test_closed_places() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var mill := world.state.add_building(_mill, Vector2i(10, 3))
	_check(world.state.execute(SetWorkerPlacesCommand.new(Vector2i(10, 3), 0)), "the mill's places are closed")
	_cause_is(world, bakery, "No flour: %s has its worker places closed" % mill.display_name, mill)


func _test_kept_back() -> void:
	var world := _make_world()
	var bakery := _staffed(world, _bakery, Vector2i(3, 3))
	var store := world.state.add_building(_storehouse, Vector2i(17, 3))
	store.storage.add_produced(_flour, 20)
	world.system.spawn_worker_at(_unit, Vector2i(20, 10))
	_check(world.state.execute(SetReserveCommand.new(_flour, 50)), "all the flour is kept back")
	_cause_is(world, bakery, "No flour: your reserve keeps it back", store)
	world.state.execute(SetReserveCommand.new(_flour, 5))
	_check(world.links.for_building(bakery) == null, "spare flour is on its way (%s)" % _why(world, bakery))
