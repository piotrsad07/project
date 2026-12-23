extends SceneTree
## Checks SwapJobsCommand: two settlers trade workplaces, a job passes to a free settler, and the
## cases that are refused (same place, nobody employed, a child, an elder, a trait). Also two
## professions trading places (the settlers walk there), carried goods, save and load, and the
## action recording.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_swap_jobs.gd

const SAVE_PATH := "user://saves/test_swap_jobs.json"
const RECORD_PATH := "user://replays/test_swap_jobs.jsonl"

var _failures: int = 0
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _log_pile: BuildingDef = load("res://data/buildings/log_pile.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


class World:
	var session: GameSession
	var state: GameState
	var system: WorkerSystem
	var cutter: PlacedBuilding
	var farm: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var centre := Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0))
	var cutter_def: BuildingDef = load("res://data/buildings/woodcutter.tres")
	var cutter := state.add_building(cutter_def, state.find_building_spot(cutter_def, centre + Vector2i(6, 0)))
	var other_cutter := state.add_building(cutter_def, state.find_building_spot(cutter_def, centre + Vector2i(-6, 0)))
	var a := system.workers[0]
	var b := system.workers[1]
	var c := system.workers[2]

	_check(not state.execute(SwapJobsCommand.new(a, b)), "two free settlers can't swap")
	state.execute(AssignWorkerCommand.new(a, cutter))
	state.execute(AssignWorkerCommand.new(b, other_cutter))
	_check(state.execute(SwapJobsCommand.new(a, b)), "two employed settlers can swap")
	_check(state.workplace_of(a) == other_cutter and state.workplace_of(b) == cutter, "they traded places")
	_check(a.workplace == other_cutter and b.workplace == cutter, "the settlers know their new workplaces")

	# Both places of a workplace full: a swap still works.
	state.execute(AssignWorkerCommand.new(c, cutter))
	_check(state.execute(SwapJobsCommand.new(a, b)), "swapping into a full workplace works")
	_check(state.assigned_workers(cutter).size() == 2 and state.assigned_workers(other_cutter).size() == 1, "the worker counts stay")
	_check(not state.execute(SwapJobsCommand.new(a, c)), "the same workplace is refused")

	var jobless := system.workers[3]
	_check(state.execute(SwapJobsCommand.new(jobless, b)), "a free settler can take over a job")
	_check(state.workplace_of(jobless) == other_cutter and state.workplace_of(b) == null and b.workplace == null, "and the other is free")

	b.age = 5
	_check(not state.execute(SwapJobsCommand.new(b, jobless)), "a child can't take a job")
	_check(not state.execute(SwapJobsCommand.new(a, a)), "one settler can't swap with themselves")

	main.queue_free()
	await process_frame

	var ctx := _make_context()
	_test_other_professions(ctx)
	_test_refusals(ctx)
	_test_carried_logs(ctx)
	_test_carried_haul(ctx)
	_test_save_load(ctx)
	_test_recording(ctx)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A farmer and a woodcutter trade: both walk to the other building and work inside it.
func _test_other_professions(ctx: SaveContext) -> void:
	var world := _make_world(ctx)
	var a := _spawn(world, Vector2i(10, 10), world.cutter)
	var b := _spawn(world, Vector2i(11, 10), world.farm)
	_step(world, func() -> bool: return a.is_at_work() and b.is_at_work())
	_check(a.indoor_building() == world.cutter and b.indoor_building() == world.farm, "both start at work")
	_check(world.state.execute(SwapJobsCommand.new(a, b)), "a woodcutter and a farmer can swap")
	_check(a.profession() == _farmhouse.required_profession and b.profession() == _woodcutter.required_profession, "they swap professions")
	_step(world, func() -> bool: return a.is_at_work() and b.is_at_work())
	_check(a.indoor_building() == world.farm and b.indoor_building() == world.cutter, "after walking, both work in their new buildings")
	_check(a.tile == world.farm.entrance_cell() and b.tile == world.cutter.entrance_cell(), "and they really stand at the new doors")


func _test_refusals(ctx: SaveContext) -> void:
	var world := _make_world(ctx)
	var young := _spawn(world, Vector2i(10, 10), world.cutter)
	var other := _spawn(world, Vector2i(11, 10), world.farm)
	other.age = world.state.rules.life.elder_age
	var heavy := "%s can't work as %s." % [other.display_name, _woodcutter.required_profession.display_name]
	_check(SwapJobsCommand.problem(world.state, young, other) == heavy, "an elder is refused heavy work, with the reason")
	_check(not world.state.execute(SwapJobsCommand.new(other, young)), "in either order")
	_check(young.workplace == world.cutter and other.workplace == world.farm, "a refused swap changes nothing")
	other.age = 20
	var picky := TraitDef.new()
	picky.blocked_professions = [_farmhouse.required_profession]
	young.traits = [picky]
	var blocked := "%s can't work as %s." % [young.display_name, _farmhouse.required_profession.display_name]
	_check(SwapJobsCommand.problem(world.state, young, other) == blocked, "a trait can block the other job")
	_check(not world.state.execute(SwapJobsCommand.new(young, other)), "so the swap is refused")


## A woodcutter bringing logs home swaps jobs: every log stays in the village.
func _test_carried_logs(ctx: SaveContext) -> void:
	var world := _make_world(ctx)
	var a := _spawn(world, Vector2i(10, 10), world.cutter)
	var b := _spawn(world, Vector2i(11, 10), world.farm)
	a.log_pile = world.state.add_pile(_log_pile, Vector2i(8, 14), 0, {_wood: 12}, a)
	_step(world, func() -> bool: return a.carried_amount > 0)
	_check(a.carried_amount > 0, "setup: the woodcutter carries logs")
	var before := _total_wood(world)
	_check(world.state.execute(SwapJobsCommand.new(a, b)), "swap while carrying logs")
	_check(a.carried_amount == 0 and _total_wood(world) == before, "the logs are kept (%d of %d)" % [_total_wood(world), before])
	_step(world, func() -> bool: return a.is_at_work() and b.is_at_work())
	_check(_total_wood(world) == before, "and still there once both are at work")


## A free settler hauling goods takes over a job: the load goes back, nothing is lost.
func _test_carried_haul(ctx: SaveContext) -> void:
	var world := _make_world(ctx)
	var worker := _spawn(world, Vector2i(10, 10), world.farm)
	var hauler := _spawn(world, Vector2i(14, 10), null)
	world.state.add_building(_storehouse, Vector2i(16, 2))
	world.state.add_pile(ctx.game_rules.pile_type, Vector2i(20, 14), 0, {_wood: 12})
	world.system.plan_pile_jobs()
	_step(world, func() -> bool: return hauler.carried_amount > 0)
	_check(hauler.job != null and hauler.carried_amount > 0, "setup: the free settler is hauling")
	var before := _total_wood(world)
	_check(world.state.execute(SwapJobsCommand.new(hauler, worker)), "a hauler on the road can take over a job")
	_check(hauler.job == null and hauler.carried_amount == 0 and _total_wood(world) == before,
			"the load is kept (%d of %d)" % [_total_wood(world), before])
	_step(world, func() -> bool: return hauler.is_at_work())
	_check(hauler.indoor_building() == world.farm and _total_wood(world) >= before, "and the new farmer gets to work")


func _test_save_load(ctx: SaveContext) -> void:
	var world := _make_world(ctx)
	var a := _spawn(world, Vector2i(10, 10), world.cutter)
	var b := _spawn(world, Vector2i(11, 10), world.farm)
	world.state.execute(SwapJobsCommand.new(a, b))
	_check(SaveLoadService.save_game(world.session, ctx, SAVE_PATH), "the village saves after a swap")
	var loaded := SaveLoadService.load_game(ctx, SAVE_PATH)
	DirAccess.remove_absolute(SAVE_PATH)
	_check(loaded != null, "and loads again: " + SaveLoadService.last_error)
	if loaded == null:
		return
	var new_a := loaded.worker_system.worker_by_id(a.settler_id)
	var new_b := loaded.worker_system.worker_by_id(b.settler_id)
	_check(new_a.workplace.grid_position == world.farm.grid_position and new_b.workplace.grid_position == world.cutter.grid_position,
			"the new workplaces are kept")
	_check(loaded.state.workplace_of(new_a) == new_a.workplace and loaded.state.workplace_of(new_b) == new_b.workplace,
			"and the game state agrees")


## The recorder writes the swap down; the line decodes into the same swap.
func _test_recording(ctx: SaveContext) -> void:
	var world := _make_world(ctx)
	var a := _spawn(world, Vector2i(10, 10), world.cutter)
	var b := _spawn(world, Vector2i(11, 10), world.farm)
	var recorder := ActionRecorder.new()
	_check(recorder.start({}, 1, world.state, world.system, RECORD_PATH), "the recording starts")
	world.state.execute(SwapJobsCommand.new(a, b))
	recorder.stop()
	var lines := FileAccess.get_file_as_string(RECORD_PATH).strip_edges().split("\n")
	DirAccess.remove_absolute(RECORD_PATH)
	var entry: Dictionary = JSON.parse_string(lines[lines.size() - 1])
	_check(entry.get("c", "") == "swap_jobs_command", "the swap is recorded: %s" % entry)
	var decoded := CommandCodec.decode(entry, world.state, world.system, {}) as SwapJobsCommand
	_check(decoded != null and decoded.first == a and decoded.second == b, "and decodes to the same settlers")
	_check(decoded != null and world.state.execute(decoded), "replaying it swaps them again")
	_check(a.workplace == world.cutter and b.workplace == world.farm, "back where they were")


## A flat grass village with one woodcutter and one farmhouse.
func _make_world(ctx: SaveContext) -> World:
	var world := World.new()
	world.session = GameSession.new()
	var settings: MapSettings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	settings.width = 40
	settings.height = 20
	world.session.settings = settings
	world.state = GameState.new(MapData.new(40, 20))
	world.state.rules = ctx.game_rules
	world.state.clock = GameClock.new(ctx.clock_def)
	world.session.state = world.state
	world.session.pathfinding = PathfindingService.new(world.state, ctx.terrain_catalog)
	world.system = WorkerSystem.new(world.state, world.session.pathfinding)
	world.session.worker_system = world.system
	world.session.path_wear = PathWearSystem.new(world.state, world.session.pathfinding, ctx.path_wear_def)
	world.session.hunger_system = HungerSystem.new(ctx.hunger_def, ctx.clock_def.seconds_per_game_hour)
	world.cutter = world.state.add_building(_woodcutter, Vector2i(2, 2))
	world.farm = world.state.add_building(_farmhouse, Vector2i(30, 2))
	return world


func _make_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.terrain_catalog = load("res://data/terrain_catalog.tres")
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = load("res://data/game_clock.tres")
	ctx.hunger_def = load("res://data/hunger.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	return ctx


func _spawn(world: World, cell: Vector2i, job: PlacedBuilding) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, cell)
	worker.age = 20
	if job != null:
		world.state.execute(AssignWorkerCommand.new(worker, job))
	return worker


## Runs the workers until `done` is true (at most two minutes of game time).
func _step(world: World, done: Callable) -> void:
	for i in 1200:
		if done.call():
			return
		world.system.tick(0.1)
		world.system.move_workers(0.1)


## All the wood in buildings, piles and hands.
func _total_wood(world: World) -> int:
	var total := 0
	for building in world.state.buildings:
		total += building.storage.get_amount(_wood)
	for worker in world.system.workers:
		if worker.carried_resource == _wood:
			total += worker.carried_amount
	return total


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1
