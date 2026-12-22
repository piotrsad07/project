extends SceneTree
## Moving a finished building (MoveBuildingCommand): the price, who may move, the move site,
## arrival with workers, residents, goods, animals and fields, cancelling, fire, saving, the
## building panel and the X key in the running game.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_move_building.gd

const STEP := 0.05

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _farm: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _coop: BuildingDef = load("res://data/buildings/chicken_coop.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var store: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_price_and_rules()
	_test_arrival()
	_test_resident_and_herd()
	_test_cancel_and_demolish()
	_test_burning_and_burned()
	_test_work_area_and_fields()
	_test_save_and_load()
	_test_panel()
	await _test_in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world(wood: int) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(50, 30))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.store = world.state.add_building(_storehouse, Vector2i(2, 2))
	world.store.storage.deposit(_wood, wood)
	world.store.storage.deposit(_stone, 30)
	return world


func _run(world: World, done: Callable, seconds: float) -> void:
	var passed := 0.0
	while not done.call() and passed < seconds:
		world.system.tick(STEP)
		world.system.move_workers(STEP)
		passed += STEP


func _move(world: World, building: PlacedBuilding, to: Vector2i, rotation: int = 0) -> PlacedBuilding:
	var command := MoveBuildingCommand.new(building.grid_position, to, rotation)
	return command.site if world.state.execute(command) else null


## Puts everything the site needs into it and lets the building arrive.
func _arrive(world: World, site: PlacedBuilding) -> void:
	for resource in site.construction.cost():
		site.storage.deposit(resource, site.construction.cost()[resource])
	world.state.finish_construction(site)


func _test_price_and_rules() -> void:
	var world := _make_world(100)
	var house := world.state.add_building(_house, Vector2i(12, 5))
	_check(world.state.move_cost(house) == {_wood: 9}, "a house costs 30% of 30 wood to move")
	_check(not world.state.execute(MoveBuildingCommand.new(house.grid_position, house.grid_position)),
			"the new spot may not overlap the old one")
	_check(not world.state.execute(MoveBuildingCommand.new(Vector2i(40, 25), Vector2i(20, 5))), "empty ground can't move")
	var site := _move(world, house, Vector2i(20, 5), 90)
	_check(site != null and site.move_of == house and house.move_site == site, "a move makes a site at the new spot")
	_check(house.grid_position == Vector2i(12, 5) and not house.is_under_construction(), "the building stays for now")
	_check(site.construction.cost() == {_wood: 9} and is_equal_approx(site.construction.build_time, 5.0),
			"the site takes 9 wood and half the build time")
	_check(world.state.stockpile.total(_wood) == 91, "the wood is reserved (%d)" % world.state.stockpile.total(_wood))
	_check(_move(world, house, Vector2i(28, 5)) == null, "no second move at once")
	_check(not world.state.can_upgrade(house), "no upgrade while moving")
	_check(_move(world, site, Vector2i(28, 5)) == null, "a site can't be moved")
	_check(world.state.site_at(house.grid_position) == site, "the building's site is the move site")
	_check(world.state.execute(PauseSiteCommand.new(house.grid_position, true)), "it can be paused")

	var poor := _make_world(8)
	var other := poor.state.add_building(_house, Vector2i(12, 5))
	_check(_move(poor, other, Vector2i(20, 5)) == null, "8 wood isn't enough")


func _test_arrival() -> void:
	var world := _make_world(100)
	var workshop := world.state.add_building(_workshop, Vector2i(12, 5))
	var builder := world.system.spawn_worker_at(_unit, workshop.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(builder, workshop))
	world.system.spawn_worker_at(_unit, Vector2i(8, 8))
	_run(world, func() -> bool: return builder.state == Worker.State.AT_WORKPLACE, 30.0)
	var old_cell := workshop.grid_position
	var old_name := workshop.display_name
	var price := world.state.move_cost(workshop)
	var before := world.state.stockpile.total(_wood)
	var site := _move(world, workshop, Vector2i(30, 15))
	_check(site != null, "(setup) the workshop can move")
	_run(world, func() -> bool: return workshop.grid_position != old_cell, 200.0)
	_check(workshop.grid_position == Vector2i(30, 15), "builders finish and the building jumps there")
	_check(not world.state.buildings.has(site) and workshop.move_site == null, "the site is gone")
	_check(world.state.building_at(Vector2i(30, 15)) == workshop and world.state.building_at(old_cell) == null,
			"the tiles changed hands")
	_check(world.service.is_walkable(old_cell) and not world.service.is_walkable(Vector2i(30, 15)),
			"and so did the walls for walkers")
	_check(workshop.display_name == old_name, "same name")
	_check(world.state.workplace_of(builder) == workshop, "the builder still works there")
	_check(before - world.state.stockpile.total(_wood) == price.get(_wood, 0), "the price was paid once")
	_run(world, func() -> bool: return builder.state == Worker.State.AT_WORKPLACE \
			and builder.tile == workshop.entrance_cell(), 60.0)
	_check(builder.tile == workshop.entrance_cell(), "and walks to the new door")


func _test_resident_and_herd() -> void:
	var world := _make_world(100)
	var house := world.state.add_building(_house, Vector2i(12, 5))
	var settler := world.system.spawn_worker(_unit, house)
	_arrive(world, _move(world, house, Vector2i(20, 5)))
	_check(settler.home == house, "residents keep their home")
	var coop := world.state.add_building(_coop, Vector2i(12, 12))
	coop.herd.count = 3
	var site := _move(world, coop, Vector2i(30, 12))
	_check(site != null and site.herd == null, "the move site keeps no animals")
	_arrive(world, site)
	_check(coop.grid_position == Vector2i(30, 12) and coop.herd.count == 3, "the animals come along")
	var second := world.state.add_building(_storehouse, Vector2i(2, 20))
	second.storage.deposit(_wood, 7)
	_arrive(world, _move(world, second, Vector2i(12, 20)))
	_check(second.storage.get_amount(_wood) == 7 and world.state.stockpile.warehouses().has(second),
			"a storehouse keeps its goods")


func _test_cancel_and_demolish() -> void:
	var world := _make_world(100)
	var house := world.state.add_building(_house, Vector2i(12, 5))
	var site := _move(world, house, Vector2i(20, 5))
	world.state.stockpile.spend({_wood: 4})
	site.storage.deposit(_wood, 4)
	_check(world.state.execute(DemolishBuildingCommand.new(site.grid_position)), "demolishing the new spot")
	_check(house.move_site == null and world.state.buildings.has(house), "only cancels the move")
	_check(world.state.stockpile.total(_wood) == 100, "and every log comes back")
	site = _move(world, house, Vector2i(20, 5))
	world.state.stockpile.spend({_wood: 4})
	site.storage.deposit(_wood, 4)
	world.state.execute(DemolishBuildingCommand.new(house.grid_position))
	_check(not world.state.buildings.has(house) and not world.state.buildings.has(site), "demolishing the old one takes both")
	_check(world.state.stockpile.total(_wood) == 115, "4 delivered back plus half the house (%d)" % world.state.stockpile.total(_wood))


func _test_burning_and_burned() -> void:
	var world := _make_world(100)
	var house := world.state.add_building(_house, Vector2i(12, 5))
	var site := _move(world, house, Vector2i(20, 5))
	house.flames = 0.5
	_check(not site.can_be_worked_on(), "a burning building's move waits")
	_check(world.state.move_problem(house) != "", "and can't be started again")
	world.state.stockpile.spend({_wood: 4})
	site.storage.deposit(_wood, 4)
	world.state.remove_building(house)   # it burns down
	_check(not world.state.buildings.has(site), "a building that burns down takes its move site along")
	_check(world.state.stockpile.total(_wood) == 100, "what was brought there is saved")


func _test_work_area_and_fields() -> void:
	var world := _make_world(100)
	var cutter := world.state.add_building(_woodcutter, Vector2i(10, 10))
	world.state.set_work_area(cutter, Rect2i(8, 8, 2, 2))
	_arrive(world, _move(world, cutter, Vector2i(13, 10)))
	_check(cutter.has_custom_work_area, "a work area still in reach stays")
	_arrive(world, _move(world, cutter, Vector2i(45, 25)))
	_check(not cutter.has_custom_work_area, "one out of reach goes back to the circle")

	var farm := world.state.add_building(_farm, Vector2i(10, 20))
	var near: Array[Vector2i] = [Vector2i(13, 20)]
	var far: Array[Vector2i] = [Vector2i(7, 20)]
	world.state.fields.add_cells(farm, near)
	world.state.fields.add_cells(farm, far)
	var to := Vector2i(13 + _farm.max_field_distance - 3, 20)
	_arrive(world, _move(world, farm, to))
	var left := world.state.fields.cells_of(farm)
	_check(left.has(near[0]) and not left.has(far[0]), "fields out of reach are removed (%s)" % str(left))


func _test_save_and_load() -> void:
	var world := _make_world(100)
	var house := world.state.add_building(_house, Vector2i(12, 5))
	var site := _move(world, house, Vector2i(20, 5), 90)
	world.state.stockpile.spend({_wood: 4})
	site.storage.deposit(_wood, 4)
	site.construction.progress = 1.5
	var data: Array = JSON.parse_string(JSON.stringify(SaveBuildingSerializer.write(world.state, world.system)))
	var state := GameState.new(MapData.new(50, 30))
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	var loaded := SaveBuildingSerializer.apply(data, state, ctx)
	var again: PlacedBuilding = loaded[loaded.size() - 1]
	_check(again != null and again.move_of == loaded[1] and loaded[1].move_site == again, "a move survives saving")
	_check(again.storage.get_amount(_wood) == 4 and is_equal_approx(again.construction.progress, 1.5)
			and again.rotation_degrees == 90 and again.construction.cost() == {_wood: 9}, "with its materials and work")


func _test_panel() -> void:
	var world := _make_world(100)
	var house := world.state.add_building(_house, Vector2i(12, 5))
	var panel := BuildingPanel.new()
	root.add_child(panel)
	panel.setup(world.state, world.system)
	panel.show_building(house)
	var button := panel.button("Move")
	_check(button != null and button.text == "Move (X): %s" % StockpileService.describe({_wood: 9}) and not button.disabled,
			"the panel offers Move with its price (%s)" % (button.text if button != null else "none"))
	var site := _move(world, house, Vector2i(20, 5))
	panel.show_building(house)
	_check(panel.button("Move") == null and panel.button("CancelMove") != null and panel.button("Pause") != null,
			"while moving: Cancel move and Pause")
	_check(panel.subtitle_text().contains("moving"), "it says so (%s)" % panel.subtitle_text())
	panel.show_building(site)
	_check(panel.button("Demolish").text == "Cancel move", "the new spot offers Cancel move")
	panel.show_building(house)
	panel.button("CancelMove").pressed.emit()
	_check(house.move_site == null, "which cancels it")
	panel.free()


func _test_in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	var free_spot := func() -> Vector2i:
		for y in state.map.height:
			for x in state.map.width:
				if state.can_place(_house, Vector2i(x, y)):
					return Vector2i(x, y)
		return Vector2i(-1, -1)
	var house := state.add_building(_house, free_spot.call())
	state.stockpile.add({_wood: 20})
	main.building_selector.select_cell(house.grid_position)
	var press := InputEventAction.new()
	press.action = "move_building"
	press.pressed = true
	main._unhandled_input(press)
	_check(placer.is_placing() and placer.moving() == house, "X starts choosing a new spot")
	placer.planning = true   # planning mode makes no difference to a move
	var to: Vector2i = free_spot.call()
	placer.place_at(to)
	_check(house.move_site != null and not house.move_site.is_planned(), "a click starts the move at once")
	_check(not placer.is_placing(), "and ends the preview")
	var view: BuildingsView = main.find_children("*", "BuildingsView", true, false)[0]
	_arrive_in(state, house.move_site)
	_check(house.grid_position == to, "(setup) it arrived")
	var model := view.model_of(house)
	_check(model != null and model.position.is_equal_approx(
			(main.get_node("MapView") as MapView).footprint_center(to, house.size())), "the model moved too")
	main.free()


func _arrive_in(state: GameState, site: PlacedBuilding) -> void:
	for resource in site.construction.cost():
		site.storage.deposit(resource, site.construction.cost()[resource])
	state.finish_construction(site)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok: ", message)
	else:
		_failures += 1
		print("  FAIL: ", message)
