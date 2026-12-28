extends SceneTree
## Elders (LifeDef.elder_age): leaving heavy work, light jobs staying open, no hauling, the faster
## work near an elder, and a free elder walking over to working people.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_elders.gd

var _failures: int = 0
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var cutter: PlacedBuilding
	var farm: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_jobs()
	_test_retiring()
	_test_help_bonus()
	_test_walking_over()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 20))
	world.state.rules = _rules
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.cutter = world.state.add_building(_woodcutter, Vector2i(2, 2))
	world.farm = world.state.add_building(_farmhouse, Vector2i(30, 2))
	return world


func _spawn(world: World, cell: Vector2i, age: int) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, cell)
	worker.age = age
	return worker


func _test_jobs() -> void:
	var world := _make_world()
	var age := _rules.life.elder_age
	var young := _spawn(world, Vector2i(10, 10), age - 1)
	var old := _spawn(world, Vector2i(11, 10), age)
	_check(not young.is_elder() and old.is_elder(), "elder from the elder age")
	_check(not world.state.can_assign_worker(old, world.cutter), "an elder can't take heavy work")
	_check(world.state.can_assign_worker(young, world.cutter), "a younger one can")
	_check(world.state.can_assign_worker(old, world.farm), "light work stays open")
	_check(not WorkerRanking.candidates(world.state, world.system.workers, world.cutter).has(old),
			"the worker picker leaves elders out of heavy work")
	_check(world.system.best_free_worker(world.cutter) == young, "so does auto-assign")
	_check(not old.can_help() and young.can_help(), "elders don't haul, build or clear")
	_check(WorkerText.job_and_age_text(old) == "Elder, age %d" % age, "called an elder: " + WorkerText.job_and_age_text(old))


func _test_retiring() -> void:
	var world := _make_world()
	var cutter := _spawn(world, Vector2i(10, 10), _rules.life.elder_age - 1)
	var farmer := _spawn(world, Vector2i(11, 10), _rules.life.elder_age - 1)
	world.state.assign_worker(cutter, world.cutter)
	world.state.assign_worker(farmer, world.farm)
	var lines: Array[String] = []
	world.system.life.news.connect(func(line: String, _who: Worker) -> void: lines.append(line))
	cutter.age += 1
	farmer.age += 1
	world.system.life.tick(1.0)
	_check(world.state.workplace_of(cutter) == null and cutter.workplace == null, "the woodcutter leaves the job")
	_check(world.state.workplace_of(farmer) == world.farm, "the farmer stays")
	_check(lines.any(func(line: String) -> bool: return line.contains("elder")), "and the player is told")


func _test_help_bonus() -> void:
	var world := _make_world()
	var reach := _rules.life.elder_reach
	_spawn(world, Vector2i(10, 10), 60)
	_spawn(world, Vector2i(10, 11), 60)
	var near := _spawn(world, Vector2i(10 + reach, 10), 25)
	var far := _spawn(world, Vector2i(11 + reach, 10), 25)
	var child := _spawn(world, Vector2i(11, 10), 8)
	var before := near.work_speed_multiplier()
	world.system.life.tick(1.0)
	_check(is_equal_approx(near.work_speed_multiplier(), before * _rules.life.elder_help_multiplier),
			"faster near elders, and two elders don't add up")
	_check(far.elder_help_factor == 1.0 and child.elder_help_factor == 1.0, "not far away, not children")
	near.tile = Vector2i(30, 15)
	world.system.life.tick(1.0)
	_check(near.elder_help_factor == 1.0, "the bonus ends on walking away")


func _test_walking_over() -> void:
	var world := _make_world()
	var farmer := _spawn(world, Vector2i(30, 8), 25)
	world.state.assign_worker(farmer, world.farm)
	_walk(world, farmer, 20.0)
	_check(farmer.is_working(), "the farmer is at work")
	var elder := _spawn(world, Vector2i(5, 15), 60)
	_check(ElderHelpTask.nearest_working(elder, world.system.workers) == farmer, "the farmer is the one to join")
	world.system.tick(1.0)
	_check(elder.task is ElderHelpTask, "the elder sets off")
	_walk(world, farmer, 40.0)
	_check(elder.state == Worker.State.HELPING, "and stands by (%s)" % WorkerText.state_text(elder))
	_check(Vector2(elder.tile - farmer.tile).length() <= _rules.life.elder_reach, "within reach")
	world.state.unassign_worker(farmer)
	farmer.set_priority(WorkPriorities.Kind.CLEAR, 0)
	elder.tick_task(0.1)
	_check(not elder.task is ElderHelpTask, "stops when nobody works nearby")


## Runs the rules in small steps, keeping everyone fed and rested.
func _walk(world: World, _who: Worker, seconds: float) -> void:
	for step in int(seconds * 10.0):
		for worker in world.system.workers:
			worker.hunger = 100.0
		world.system.tick(0.1)
		world.system.move_workers(0.1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)
