extends SceneTree
## Pause and "Build this first" on construction sites (and upgrades): deliveries, builders,
## saving, the progress bar colour, and the buttons in the building panel.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_site_orders.gd

const STEP := 0.05

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var store: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_commands()
	_test_paused_site_gets_nothing()
	_test_pause_lets_carriers_finish()
	_test_storehouse_hauler_goes_back()
	_test_free_hauler_switches_once()
	_test_build_first_gets_goods_first()
	_test_builders_stop_and_switch()
	_test_save_and_load()
	_test_panel_and_bar()
	_test_plan_costs_and_blocks_nothing()
	_test_starting_plans()
	_test_plans_count_for_doors()
	_test_plan_views()
	await _test_planning_in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world(wood: int) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 24))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.store = world.state.add_building(_storehouse, Vector2i(2, 2))
	world.store.storage.deposit(_wood, wood)
	return world


func _site(world: World, cell: Vector2i, stocked: bool = false) -> PlacedBuilding:
	var site := world.state.add_construction_site(_house, cell)
	if stocked:
		for resource in _house.cost:
			site.storage.deposit(resource, _house.cost[resource])
	return site


func _run(world: World, done: Callable, seconds: float) -> void:
	var passed := 0.0
	while not done.call() and passed < seconds:
		world.system.tick(STEP)
		world.system.move_workers(STEP)
		passed += STEP


func _jobs_to(world: World, site: PlacedBuilding) -> Array[Job]:
	var result: Array[Job] = []
	for job in world.system.board.open_jobs() + world.system.board.claimed_jobs():
		if job.target == site:
			result.append(job)
	return result


func _builder_in(world: World, workshop: PlacedBuilding) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, workshop.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, workshop))
	return worker


func _test_commands() -> void:
	var world := _make_world(100)
	var a := _site(world, Vector2i(12, 5))
	var b := _site(world, Vector2i(18, 5))
	_check(not world.state.execute(PauseSiteCommand.new(Vector2i(30, 20), true)), "empty ground can't be paused")
	_check(not world.state.execute(PauseSiteCommand.new(world.store.grid_position, true)), "nor a finished building")
	_check(world.state.execute(BuildFirstCommand.new(a.grid_position, true)), "a site can be put first")
	_check(world.state.execute(BuildFirstCommand.new(b.grid_position, true)), "then another one")
	_check(not a.is_first_in_line() and b.is_first_in_line(), "the mark moves: only one is first")
	_check(world.state.execute(PauseSiteCommand.new(b.grid_position, true)), "it can be paused")
	_check(not b.can_be_worked_on() and not b.is_first_in_line(), "which takes it off first place")
	_check(not world.state.execute(PauseSiteCommand.new(b.grid_position, true)), "pausing twice is refused")
	world.state.execute(BuildFirstCommand.new(b.grid_position, true))
	_check(b.can_be_worked_on() and b.is_first_in_line(), "putting a paused site first resumes it")


func _test_paused_site_gets_nothing() -> void:
	var world := _make_world(100)
	var site := _site(world, Vector2i(12, 5))
	world.system.plan_jobs()
	_check(not _jobs_to(world, site).is_empty(), "(setup) the site asks for wood")
	world.state.execute(PauseSiteCommand.new(site.grid_position, true))
	_check(_jobs_to(world, site).is_empty(), "pausing removes its jobs")
	world.system.spawn_worker_at(_unit, Vector2i(8, 8))
	_run(world, func() -> bool: return false, 10.0)
	_check(site.storage.is_empty() and _jobs_to(world, site).is_empty(), "nothing is brought while paused")
	world.state.execute(PauseSiteCommand.new(site.grid_position, false))
	_run(world, func() -> bool: return site.construction.has_all_materials(), 60.0)
	_check(site.construction.has_all_materials(), "after resuming it is supplied")


func _test_pause_lets_carriers_finish() -> void:
	var world := _make_world(100)
	var site := _site(world, Vector2i(24, 10))
	var worker := world.system.spawn_worker_at(_unit, Vector2i(5, 6))
	_run(world, func() -> bool: return worker.carried_amount > 0, 30.0)
	var carried := worker.carried_amount
	world.state.execute(PauseSiteCommand.new(site.grid_position, true))
	_check(carried > 0 and worker.carried_amount == carried, "a carrier holding goods keeps them")
	_run(world, func() -> bool: return worker.carried_amount == 0, 30.0)
	_check(site.storage.get_amount(_wood) == carried, "and delivers them (%d)" % site.storage.get_amount(_wood))
	_run(world, func() -> bool: return false, 5.0)
	_check(site.storage.get_amount(_wood) == carried, "but nothing more comes")
	_check(world.store.storage.available_to_take(_wood) == 100 - carried, "no wood stays promised")

	var other := _make_world(100)
	var waiting := _site(other, Vector2i(24, 10))
	var walker := other.system.spawn_worker_at(_unit, Vector2i(30, 20))
	_run(other, func() -> bool: return walker.state == Worker.State.TO_PICKUP, 10.0)
	other.state.execute(PauseSiteCommand.new(waiting.grid_position, true))
	_check(walker.state == Worker.State.IDLE and walker.job == null, "a carrier with empty hands stops")
	_check(other.store.storage.available_to_take(_wood) == 100, "and its wood is free again")


func _test_storehouse_hauler_goes_back() -> void:
	var world := _make_world(100)
	var site := _site(world, Vector2i(30, 10))
	var hauler := world.system.spawn_worker_at(_unit, world.store.entrance_cell())
	_check(world.state.execute(AssignWorkerCommand.new(hauler, world.store)), "(setup) a storehouse hauler")
	_run(world, func() -> bool: return hauler.state == Worker.State.TO_PICKUP and hauler.job != null and hauler.carried_amount == 0, 30.0)
	world.state.execute(PauseSiteCommand.new(site.grid_position, true))
	_check(hauler.job == null, "pausing takes its job away")
	_run(world, func() -> bool: return hauler.is_at_work(), 30.0)
	_check(hauler.is_at_work(), "and it goes back into the storehouse")


func _test_free_hauler_switches_once() -> void:
	var world := _make_world(100)
	var worker := world.system.spawn_worker_at(_unit, Vector2i(8, 12))
	var near := _site(world, Vector2i(8, 10), true)
	var far := _site(world, Vector2i(30, 10), true)
	_run(world, func() -> bool: return worker.is_building(), 30.0)
	_check(worker.building_site() == near, "(setup) a free hauler builds the nearer site")
	world.state.execute(BuildFirstCommand.new(far.grid_position, true))
	_run(world, func() -> bool: return worker.building_site() == far, 5.0)
	_check(worker.building_site() == far, "it moves to the first site")
	_run(world, func() -> bool: return worker.is_building(), 30.0)
	_check(worker.is_building() and worker.building_site() == far, "and builds there")


func _test_build_first_gets_goods_first() -> void:
	var world := _make_world(30)   # enough for one house only
	var a := _site(world, Vector2i(12, 5))
	var b := _site(world, Vector2i(20, 5))
	world.system.plan_jobs()
	_check(not _jobs_to(world, a).is_empty() and _jobs_to(world, b).is_empty(), "(setup) the older site asks first")
	world.state.execute(BuildFirstCommand.new(b.grid_position, true))
	_check(_jobs_to(world, a).is_empty() and not _jobs_to(world, b).is_empty(), "the first site takes the wood over")
	world.system.spawn_worker_at(_unit, Vector2i(8, 8))
	_run(world, func() -> bool: return b.construction.has_all_materials(), 90.0)
	_check(b.construction.has_all_materials() and a.storage.is_empty(), "and it all goes there")


func _test_builders_stop_and_switch() -> void:
	var world := _make_world(100)
	var workshop := world.state.add_building(_workshop, Vector2i(2, 10))
	var worker := _builder_in(world, workshop)
	var near := _site(world, Vector2i(8, 10), true)
	var far := _site(world, Vector2i(30, 10), true)
	_run(world, func() -> bool: return worker.is_building(), 30.0)
	_check(worker.building_site() == near, "(setup) the builder takes the nearer site")
	world.state.execute(BuildFirstCommand.new(far.grid_position, true))
	_check(worker.building_site() == far, "it switches to the site put first")
	_run(world, func() -> bool: return worker.is_building(), 30.0)
	var done := far.construction.progress
	world.state.execute(PauseSiteCommand.new(far.grid_position, true))
	_check(worker.building_site() != far, "pausing sends the builder away")
	_run(world, func() -> bool: return worker.building_site() == near, 30.0)
	_check(worker.building_site() == near, "on to the next site")
	_check(is_equal_approx(far.construction.progress, done), "and the paused site keeps its progress")


func _test_save_and_load() -> void:
	var world := _make_world(100)
	var a := _site(world, Vector2i(12, 5))
	var b := _site(world, Vector2i(20, 5))
	world.state.execute(PauseSiteCommand.new(a.grid_position, true))
	world.state.execute(BuildFirstCommand.new(b.grid_position, true))
	var data: Array = JSON.parse_string(JSON.stringify(SaveBuildingSerializer.write(world.state, world.system)))
	var loaded := _load(data)
	_check(loaded[1].construction.paused and loaded[2].is_first_in_line(), "paused and first survive save and load")
	_plan(world, Vector2i(28, 5))
	var plans := _load(JSON.parse_string(JSON.stringify(SaveBuildingSerializer.write(world.state, world.system))))
	_check(plans[3].is_planned(), "so does a plan")
	for entry in data:
		entry.erase("paused")
		entry.erase("build_first")
	var older := _load(data)
	_check(older[1].can_be_worked_on() and not older[2].is_first_in_line(), "an older save loads with both off")


func _load(data: Array) -> Array[PlacedBuilding]:
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	return SaveBuildingSerializer.apply(data, GameState.new(MapData.new(40, 24)), ctx)


func _test_panel_and_bar() -> void:
	var world := _make_world(100)
	var site := _site(world, Vector2i(12, 5))
	var panel := BuildingPanel.new()
	root.add_child(panel)
	panel.setup(world.state, world.system)
	panel.show_building(site)
	_check(panel.subtitle_text() == "Construction site", "the panel shows a site (%s)" % panel.subtitle_text())
	_check(panel.storage_texts() == ["0 / 30 wood"], "with its materials (%s)" % str(panel.storage_texts()))
	_check(panel.button("Demolish") != null and panel.button("Upgrade") == null, "with Demolish, no Upgrade")
	panel.button("Pause").pressed.emit()
	_check(not site.can_be_worked_on(), "Pause pauses")
	var bar := ConstructionProgressBar.new()
	bar.show_site(site.construction)
	_check(bar.fill_color() == ConstructionProgressBar.PAUSED_COLOR, "a paused bar is grey")
	panel.show_building(site)
	_check(panel.button("Pause").text == "Resume", "the button offers Resume")
	panel.button("BuildFirst").pressed.emit()
	_check(site.is_first_in_line() and site.can_be_worked_on(), "Build this first marks and resumes")
	bar.show_site(site.construction)
	_check(bar.fill_color() == ConstructionProgressBar.FIRST_COLOR, "the first bar is blue")
	bar.free()

	var house := world.state.add_building(_house, Vector2i(24, 5))
	world.state.add_upgrade_site(house)
	panel.show_building(house)
	_check(panel.subtitle_text().ends_with("upgrading"), "an upgrading house (%s)" % panel.subtitle_text())
	panel.button("Pause").pressed.emit()
	_check(house.upgrade_site.construction.paused and not house.is_under_construction(), "its upgrade can be paused")
	panel.free()


func _plan(world: World, cell: Vector2i) -> PlacedBuilding:
	var command := PlaceBuildingCommand.new(_house, cell, 0, true)
	return command.site if world.state.execute(command) else null


func _test_plan_costs_and_blocks_nothing() -> void:
	var world := _make_world(0)
	var site := _plan(world, Vector2i(12, 5))
	_check(site != null and site.is_planned(), "a plan needs no wood")
	_check(world.service.is_walkable(Vector2i(12, 5)), "settlers walk across it")
	_check(not world.state.can_place(_house, Vector2i(12, 5)), "but the spot is held")
	world.store.storage.deposit(_wood, 100)
	_check(world.state.stockpile.total(_wood) == 100, "no wood is reserved for it")
	world.system.plan_jobs()
	_check(_jobs_to(world, site).is_empty(), "nothing is brought")
	_check(not world.state.execute(PauseSiteCommand.new(site.grid_position, true)), "a plan can't be paused")
	_check(not world.state.execute(BuildFirstCommand.new(site.grid_position, true)), "nor put first")
	var demolish := DemolishBuildingCommand.new(site.grid_position)
	_check(world.state.execute(demolish) and demolish.refund.is_empty(), "demolishing a plan is free")
	_check(world.state.stockpile.total(_wood) == 100, "and changes no goods")


func _test_starting_plans() -> void:
	var world := _make_world(30)   # enough to start one of two
	var a := _plan(world, Vector2i(12, 5))
	var b := _plan(world, Vector2i(20, 5))
	var walker := world.system.spawn_worker_at(_unit, a.grid_position)
	_check(world.state.start_problem(a) == "Someone is standing there", "start waits for the spot")
	walker.tile = Vector2i(8, 8)
	var all := StartAllPlannedCommand.new()
	_check(world.state.execute(all) and all.started == 1, "Start all starts what the goods cover")
	_check(not a.is_planned() and b.is_planned(), "the one placed first")
	_check(all.summary(world.state).begins_with("Started 1 building, 1 still planned (Needs"), "and says so (%s)" % all.summary(world.state))
	_check(not world.service.is_walkable(a.grid_position), "a started site blocks")
	_check(world.state.stockpile.total(_wood) == 0, "and reserves its wood")
	_check(not world.state.execute(StartBuildingCommand.new(b.grid_position)), "the other can't start yet")
	world.store.storage.deposit(_wood, 30)
	_check(world.state.execute(StartBuildingCommand.new(b.grid_position)), "until there is wood")
	_run(world, func() -> bool: return a.construction.has_all_materials(), 90.0)
	_check(a.construction.has_all_materials(), "started sites get supplied")


func _test_plans_count_for_doors() -> void:
	var world := _make_world(100)
	world.system.spawn_worker_at(_unit, Vector2i(30, 20))
	var first := _plan(world, Vector2i(12, 5))
	var door := first.entrance_cell()
	_check(not world.state.can_place(_house, door), "nothing can be planned on a plan's door")
	var around: Array[Vector2i] = []
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		var cell: Vector2i = door + offset
		if world.state.building_at(cell) == null:
			around.append(cell)
	for i in around.size() - 1:
		world.state.add_construction_site(_house, around[i], 0, true)
	_check(not world.state.can_place(_house, around[-1]), "plans can't wall in a planned door")


func _test_plan_views() -> void:
	var world := _make_world(100)
	var panel := BuildingPanel.new()
	root.add_child(panel)
	panel.setup(world.state, world.system)
	var site := _plan(world, Vector2i(12, 5))
	panel.show_building(site)
	_check(panel.subtitle_text() == "Construction site, planned", "the panel says planned (%s)" % panel.subtitle_text())
	_check(panel.button("Pause") == null and panel.button("Start") != null, "with Start building only")
	panel.button("Start").pressed.emit()
	_check(not site.is_planned(), "which starts it")
	panel.free()


## The whole scene: the key, the build menu, the placer, the ghost and "Start all planned".
func _test_planning_in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var menu: BuildPanel = main.get_node("UI/BuildPanel")
	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	var press := InputEventAction.new()
	press.action = "plan_mode"
	press.pressed = true
	menu._unhandled_input(press)
	_check(menu.is_planning() and placer.planning, "the plan_mode key switches planning on")
	var cell := Vector2i(-1, -1)
	for y in state.map.height:
		for x in state.map.width:
			if cell.x < 0 and state.can_place(_house, Vector2i(x, y)):
				cell = Vector2i(x, y)
	placer.start_placing(_house)
	placer.place_at(cell)
	var site := state.building_at(cell)
	_check(site != null and site.is_planned(), "a click places a plan")
	var view: BuildingsView = main.find_children("*", "BuildingsView", true, false)[0]
	_check(view.plan_label_of(site) != null and view.bar_of(site) == null, "shown with a Planned label and no bar")
	var start_all := menu.find_child("StartAllPlanned", true, false) as Button
	_check(start_all.visible and start_all.text == "Start all planned (1)", "the menu offers Start all (%s)" % start_all.text)
	start_all.pressed.emit()
	_check(site.is_planned() == (state.start_problem(site) != ""), "pressing it starts what it can")
	if not site.is_planned():
		_check(view.plan_label_of(site) == null and view.bar_of(site) != null, "then it looks like a normal site")
		_check(not start_all.visible, "and the button goes away")
	main.free()


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		_failures += 1
		print("  FAIL: ", message)
