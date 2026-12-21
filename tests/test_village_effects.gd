extends SceneTree
## Village-wide temporary effects (VillageEffects): they add up, replace by id, run out, change
## work speed, walking speed and hunger drain, and survive saving.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_village_effects.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_list()
	_test_workers()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_list() -> void:
	var effects := VillageEffects.new()
	_check(effects.add(&"a", Stats.WORK_SPEED, 0.1, 10.0), "an effect can be added")
	effects.add(&"b", Stats.WORK_SPEED, 0.2, 20.0)
	_check(is_equal_approx(effects.bonus(Stats.WORK_SPEED), 0.3), "effects add up")
	effects.add(&"a", Stats.WORK_SPEED, 0.05, 10.0)
	_check(is_equal_approx(effects.bonus(Stats.WORK_SPEED), 0.25), "same id replaces")
	_check(not effects.add(&"c", Stats.YIELD, 0.1, 10.0), "unsupported stat is refused")
	var copy := VillageEffects.new()
	copy.import_list(JSON.parse_string(JSON.stringify(effects.export_list())))
	_check(is_equal_approx(copy.bonus(Stats.WORK_SPEED), 0.25) and copy.until_hours(&"b") == 20.0, "export and import round trip")
	effects.expire(10.0)
	_check(not effects.has(&"a") and effects.has(&"b"), "ended effects are dropped")
	effects.remove(&"b")
	_check(effects.bonus(Stats.WORK_SPEED) == 0.0, "removed effects stop counting")


func _test_workers() -> void:
	var state := GameState.new(MapData.new(20, 20))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var worker := system.spawn_worker_at(_unit, Vector2i(3, 3))
	worker.traits.clear()
	var work := worker.work_speed_multiplier()
	var walk := worker.walker.speed
	state.add_village_effect(&"w", Stats.WORK_SPEED, 0.5, 5.0)
	state.add_village_effect(&"m", Stats.MOVE_SPEED, -0.5, 5.0)
	_check(is_equal_approx(worker.work_speed_multiplier(), work * 1.5), "work speed rises")
	_check(is_equal_approx(worker.walker.speed, walk * 0.5), "walking slows")
	var late := system.spawn_worker_at(_unit, Vector2i(5, 5))
	_check(late.village_factor(Stats.WORK_SPEED) == 1.5, "newcomers get the effect too")
	state.clock.total_hours += 6.0
	system.tick(0.05)
	_check(is_equal_approx(worker.work_speed_multiplier(), work) and is_equal_approx(worker.walker.speed, walk), "speeds return when time is up")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAILED: " + what)
