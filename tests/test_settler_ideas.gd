extends SceneTree
## The five settler ideas: a newcomer's traits stay hidden for days, the Mender and Second trip
## perks, what the next levels give, and the debug overlay's skill keys. (No fading: test_skill_stats.)
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_settler_ideas.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")
var _skills: SkillCatalog


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_skills = _unit.skills
	_test_hidden_traits()
	_test_mender()
	_test_second_trip()
	_test_gains_text()
	_test_debug_level()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 30))
	var rules := GameRulesDef.new()
	rules.fire = load("res://data/fire.tres")
	world.state.rules = rules
	world.state.clock = GameClock.new(_clock_def)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	return world


func _set_level(worker: Worker, id: StringName, level: int) -> void:
	var skill := _skills.find(id)
	worker.skills.xp[skill.id] = level * skill.xp_per_level


func _run(world: World, seconds: float) -> void:
	for i in int(seconds / 0.05):
		world.system.tick(0.05)
		world.system.move_workers(0.05)


func _test_hidden_traits() -> void:
	var world := _world()
	var worker := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	_check(worker.days_until_known == 0, "a starting settler is known at once")
	worker.days_until_known = 3
	var def: PopulationDef = load("res://data/population.tres")
	_check(def.days_to_know == 3, "a newcomer takes 3 days")
	var population := PopulationSystem.new(def, world.state, world.system, _unit, Callable())
	population._age_everyone()
	_check(worker.days_until_known == 2, "one day less each day")
	var data := SaveWorkerSerializer.write_workers(world.system, world.state)
	_check(data[0]["days_until_known"] == 2, "saved")


func _test_mender() -> void:
	var world := _world()
	var house := world.state.add_building(_house, Vector2i(8, 8))
	var worker := world.system.spawn_worker_at(_unit, Vector2i(12, 12))
	world.system.fire.ignite(house)
	house.fire_damage = 0.4
	house.flames = 0.01
	world.system.fire.douse(house)
	_check(not house.is_burning() and house.needs_repair(), "the damage stays once the fire is out")
	_run(world, 2.0)
	_check(house.fire_damage == 0.4, "nobody without the perk repairs it")
	_set_level(worker, &"building", 50)
	_check(worker.has_ability(Stats.REPAIR), "Building 50 gives Mender")
	_run(world, 90.0)
	_check(house.fire_damage == 0.0, "a mender repairs it (left %.2f)" % house.fire_damage)


func _test_second_trip() -> void:
	var world := _world()
	var worker := world.system.spawn_worker_at(_unit, Vector2i(12, 12))
	var routine_def: DailyRoutineDef = load("res://data/daily_routine.tres")
	world.system.set_routine_def(routine_def)
	world.state.clock.total_hours = routine_def.hours_for(0, 0).y + 0.5
	var asked: Array[int] = [0]
	worker.extra_trip_planner = func() -> bool:
		asked[0] += 1
		return false
	worker.try_off_duty()
	_check(asked[0] == 0, "no extra trip without the perk")
	worker.drop_task()
	_set_level(worker, &"strength", 50)
	worker.try_off_duty()
	worker.drop_task()
	worker.try_off_duty()
	_check(asked[0] == 1, "one extra trip an evening")


func _test_gains_text() -> void:
	var building := _skills.find(&"building")
	_check(SkillGainsText.next_level(building, 30) == 50, "the next step is 50")
	_check(SkillGainsText.describe(building, 30, 100).contains("Level 50:"), "says what level 50 gives")
	_check(SkillGainsText.describe(building, 30, 100).contains("Mender"), "names the perk")
	_check(not SkillGainsText.describe(building, 100, 100).contains("Level"), "nothing more at the cap")


func _test_debug_level() -> void:
	var world := _world()
	var worker := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	var building := _skills.find(&"building")
	_check(world.state.execute(SetSkillLevelCommand.new(worker, building, 75)), "the command runs")
	_check(worker.skills.level(building) == 75, "level set")
	world.state.execute(SetSkillLevelCommand.new(worker, building, 500))
	_check(worker.skills.level(building) == worker.skills.cap(building), "never past the cap")
	_check(DebugStatsOverlay.describe(worker).contains("work_speed"), "the overlay lists the stats")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("PASS: " + what)
	else:
		_failures += 1
		print("FAIL: " + what)
