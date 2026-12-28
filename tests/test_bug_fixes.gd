extends SceneTree
## Regression tests for the faults found by the whole-game bug check of 2026-12-23.
## Run: godot --headless -s res://tests/test_bug_fixes.gd

const HOUSE := preload("res://data/buildings/house.tres")
const STORE := preload("res://data/buildings/storehouse.tres")
const BERRIES := preload("res://data/resources/berries.tres")

var _unit: UnitDef
var _ctx: SaveContext
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	WorkerProfiles.neutral_stats = true
	_unit = load("res://data/units/worker.tres")
	var main := _new_game(load("res://data/start_settings.tres"), 1)
	_ctx = main.saves.make_save_context()
	_test_sleeper_is_not_picked(main)
	main.free()
	_test_meal_survives_saving()
	_test_new_home_at_night()
	_test_grandparents_do_not_marry()
	_test_names_of_the_departed()
	_test_statuses_are_saved()
	_test_burning_building_stays()
	_test_hunter_and_mine_with_full_store()
	_test_hunter_keeps_to_work_area()
	_test_part_load_after_a_day()
	_test_stumps_stay()
	_test_small_things()
	await process_frame
	_test_no_start_is_shut_in()
	print("FAILURES %d" % _failures if _failures > 0 else "PASS test_bug_fixes")
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL ", what)


func _new_game(start: StartSettings, seed_value: int) -> Node:
	load("res://scripts/main.gd").pending_start = start
	MapView.pending_seed = seed_value
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	main.set_process(false)
	return main


## A 40 x 40 field of grass with no one on it.
func _session() -> GameSession:
	var settings: MapSettings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	settings.map_seed = 4242
	settings.width = 40
	settings.height = 40
	var map := MapGenerator.generate(settings)
	for x in 40:
		for y in 40:
			map.set_tile(x, y, MapData.Tile.GRASS)
	var session := GameSession.new()
	session.settings = settings
	session.state = GameState.new(map)
	session.state.rules = _ctx.game_rules
	session.state.clock = GameClock.new(_ctx.clock_def)
	session.pathfinding = PathfindingService.new(session.state, _ctx.terrain_catalog)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.worker_system.set_hunger_def(_ctx.hunger_def)
	session.worker_system.set_routine_def(_ctx.daily_routine_def)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, _ctx.path_wear_def)
	session.worker_system.wear = session.path_wear
	session.hunger_system = HungerSystem.new(_ctx.hunger_def, session.state.clock.def.seconds_per_game_hour)
	return session


func _run_for(session: GameSession, seconds: float) -> void:
	TestHelpers.run_until(session.worker_system, func() -> bool: return false, seconds)


func _reload(session: GameSession) -> GameSession:
	var text := JSON.stringify(SaveLoadService.to_dictionary(session, _ctx))
	return SaveLoadService.from_dictionary(JSON.parse_string(text), _ctx)


func _set_hour(session: GameSession, hour: int) -> void:
	for h in 48:
		session.state.clock.total_hours = float(h)
		if session.state.clock.hour() == hour:
			return


func _test_sleeper_is_not_picked(main: Node) -> void:
	var state: GameState = main.game_state
	var spot := TestHelpers.find_grass_area(state.map, 8, 8)
	var house := state.add_building(HOUSE, spot + Vector2i(2, 2))
	var worker: Worker = main.worker_system.spawn_worker(_unit, house)
	for h in 48:
		state.clock.total_hours = float(h)
		if state.clock.hour() == 23:
			break
	worker.begin(HomeTask.new(main.worker_system.routine, main.pathfinding))
	var view: MapView = main.get_node("MapView")
	var door := view.tile_units_to_world(worker.walker.position)
	_check(worker.is_indoors() and main.worker_selector.worker_near(door) != worker, "a sleeper indoors can't be clicked")


func _test_meal_survives_saving() -> void:
	var session := _session()
	var store := session.state.add_building(STORE, Vector2i(10, 10))
	store.storage.deposit(BERRIES, 20)
	var worker := session.worker_system.spawn_worker_at(_unit, Vector2i(14, 16))
	worker.hunger = 5.0
	TestHelpers.run_until(session.worker_system, func() -> bool: return worker.state == Worker.State.EATING, 30.0)
	var loaded := _reload(session)
	_check(loaded.worker_system.workers[0].hunger > 5.0, "a meal in progress is not lost by saving")


func _test_new_home_at_night() -> void:
	var session := _session()
	_set_hour(session, 23)
	session.state.add_building(STORE, Vector2i(10, 10))
	var worker := session.worker_system.spawn_worker_at(_unit, Vector2i(20, 20))
	worker.begin(HomeTask.new(session.worker_system.routine, session.pathfinding))
	_run_for(session, 40.0)
	var house := session.state.add_building(HOUSE, Vector2i(24, 24))
	_run_for(session, 60.0)
	_check(worker.home == house and worker.is_indoors(), "a sleeper walks to a home got at night")


func _test_grandparents_do_not_marry() -> void:
	var session := _session()
	session.state.add_building(HOUSE, Vector2i(10, 10))
	var system := session.worker_system
	var old := system.spawn_worker_at(_unit, Vector2i(5, 5), Worker.Gender.MALE)
	var parent := system.spawn_worker_at(_unit, Vector2i(6, 5), Worker.Gender.MALE)
	var child := system.spawn_worker_at(_unit, Vector2i(7, 5), Worker.Gender.FEMALE)
	old.age = 60
	child.age = 18
	parent.father_id = old.settler_id
	child.father_id = parent.settler_id
	system.remove_worker(parent)
	system.settle_homeless()
	_check(old.home == child.home and child.partner_id != old.settler_id, "a grandparent never marries a grandchild")


func _test_names_of_the_departed() -> void:
	var session := _session()
	var house := session.state.add_building(HOUSE, Vector2i(10, 10))
	var worker := session.worker_system.spawn_worker(_unit, house)
	var names := NameListDef.new()
	names.names = PackedStringArray([worker.first_name])
	session.worker_system.remove_worker(worker)
	var loaded := _reload(session)
	_check(loaded.worker_system.names.next(names) != names.names[0], "a dead settler's name stays taken after a load")


func _test_statuses_are_saved() -> void:
	var session := _session()
	var cutter := session.state.add_building(load("res://data/buildings/woodcutter.tres"), Vector2i(20, 10))
	cutter.set_status("No trees")
	_check(_reload(session).state.buildings[0].status == "No trees", "a building's status is there after a load")


func _test_burning_building_stays() -> void:
	var session := _session()
	var house := session.state.add_building(HOUSE, Vector2i(10, 10))
	house.flames = 0.5
	_check(not session.state.execute(DemolishBuildingCommand.new(house.grid_position)),
			"a burning building can't be demolished")


func _test_hunter_and_mine_with_full_store() -> void:
	var session := _session()
	var lodge_type: BuildingDef = load("res://data/buildings/hunter_lodge.tres")
	var lodge := session.state.add_building(lodge_type, Vector2i(10, 10))
	lodge.storage.add_produced(lodge_type.output, 1000)
	session.state.life.animals.append(Vector2i(12, 14))
	var hunter := session.worker_system.spawn_worker_at(_unit, lodge.entrance_cell())
	session.state.assign_worker(hunter, lodge)
	var animals := session.state.life.animals.size()
	_run_for(session, 120.0)
	_check(session.state.life.animals.size() >= animals, "a full lodge kills nothing")


func _test_hunter_keeps_to_work_area() -> void:
	var session := _session()
	var lodge := session.state.add_building(load("res://data/buildings/hunter_lodge.tres"), Vector2i(10, 10))
	lodge.set_work_area(Rect2i(28, 28, 6, 6))
	session.state.life.animals.append(Vector2i(30, 30))
	session.state.life.animals.append(Vector2i(12, 14))
	session.state.life.animals.assign([Vector2i(12, 14), Vector2i(30, 30)])
	_check(Wildlife.hunt_in(session.state, lodge) and session.state.life.animals == [Vector2i(12, 14)],
			"the hunter hunts only in the chosen area")


func _test_part_load_after_a_day() -> void:
	var session := _session()
	var store := session.state.add_building(STORE, Vector2i(10, 10))
	var farm := session.state.add_building(load("res://data/buildings/farmhouse.tres"), Vector2i(18, 10))
	var flax: ResourceDef = load("res://data/resources/flax.tres")
	farm.storage.add_produced(flax, 8)
	session.worker_system.spawn_worker_at(_unit, Vector2i(14, 16))
	_run_for(session, 30.0)
	_check(store.storage.get_amount(flax) == 0, "less than a load waits at first")
	session.state.clock.total_hours += session.state.rules.part_load_after_hours + 1.0
	_run_for(session, 60.0)
	_check(store.storage.get_amount(flax) == 8, "a part load is fetched after a day")


func _test_stumps_stay() -> void:
	var session := _session()
	var farm := session.state.add_building(load("res://data/buildings/farmhouse.tres"), Vector2i(10, 10))
	var cell := Vector2i(14, 10)
	session.state.set_tile(cell, MapData.Tile.STUMP)
	session.state.fields.add_cells(farm, [cell] as Array[Vector2i])
	var loaded := _reload(session)
	loaded.state.fields.remove_cells([cell] as Array[Vector2i])
	_check(loaded.state.map.get_tile(cell.x, cell.y) == MapData.Tile.STUMP, "removing a field leaves its stump")


func _test_small_things() -> void:
	var session := _session()
	var house := session.state.add_building(HOUSE, Vector2i(10, 10))
	var child := session.worker_system.spawn_worker(_unit, house)
	child.age = 5
	_check(WorkerText.profession_name(child) == "Child", "a child is not called a hauler")
	_check(not PlantingSpots.new(session.state, session.pathfinding).can_still_plant(house.entrance_cell()),
			"no sapling on a doorstep")
	var needs: VillageNeedsDef = load("res://data/village_needs.tres")
	_check(needs.ignored_statuses.has("Nothing to haul") and needs.ignored_statuses.has("Resting fields")
			and needs.ignored_statuses.has("Trees are growing"), "quiet states are not warnings")
	var site := session.state.add_construction_site(HOUSE, Vector2i(10, 10))
	site.upgrade_of = house
	_check(not BrowseOrder.by_type(session.state.buildings).has(site), "the arrows skip upgrade sites")


func _test_no_start_is_shut_in() -> void:
	for seed_value: int in [5, 98, 163]:
		var main := _new_game(load("res://data/start_settings.tres"), seed_value)
		var wanted: int = main.start_settings.starting_workers
		_check(main.worker_system.workers.size() == wanted, "seed %d starts with everyone" % seed_value)
		main.free()
	for seed_value: int in [16, 20, 24, 44]:
		var main := _new_game(load("res://data/starts/ruined_hamlet.tres"), seed_value)
		var from: Vector2i = main.worker_system.workers[0].tile
		for building: PlacedBuilding in main.game_state.buildings:
			if building.type.is_house():
				_check(not main.pathfinding.find_path(from, building.entrance_cell()).is_empty()
						or from == building.entrance_cell(), "seed %d: every house can be walked to" % seed_value)
		main.free()
