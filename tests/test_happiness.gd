extends SceneTree
## Happiness: the reasons and their points, work speed, remembered good moments, the village
## average, and saving.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_happiness.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _def: HappinessDef = load("res://data/happiness.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _fish: ResourceDef = load("res://data/resources/fish.tres")
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	_test_work_speed()
	_test_home_and_hardship()
	_test_meals()
	_test_company()
	_test_moments()
	_test_village_average()
	_test_no_rules()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _system(rules: GameRulesDef = null) -> WorkerSystem:
	var state := GameState.new(MapData.new(30, 20))
	state.rules = rules if rules != null else _rules
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	system.set_hunger_def(_hunger)
	return system


func _spawn(system: WorkerSystem) -> Worker:
	return system.spawn_worker_at(_unit, Vector2i(2, 16))


func _test_data() -> void:
	_check(_rules.happiness == _def, "the game rules use data/happiness.tres")
	_check(is_equal_approx(_rules.homeless_work_multiplier, 1.0), "being homeless no longer slows work by itself")
	_check(not _wheat.adds_variety and _berries.adds_variety, "wheat never counts as variety")


func _test_work_speed() -> void:
	_check(is_equal_approx(_def.work_multiplier(0), 0.85), "0.85x at 0")
	_check(is_equal_approx(_def.work_multiplier(50), 1.0), "1.0x at 50")
	_check(is_equal_approx(_def.work_multiplier(100), 1.15), "1.15x at 100")
	_check(is_equal_approx(_def.work_multiplier(30), 0.94), "smooth in between")


func _test_home_and_hardship() -> void:
	var system := _system()
	var worker := _spawn(system)
	system.happiness.refresh()
	_check(worker.happiness == 30, "homeless: 50 - 20 = 30, got %d" % worker.happiness)
	_check(is_equal_approx(worker.work_speed_multiplier(), 0.94), "and works a little slower")
	system._state.add_building(_house, Vector2i(8, 4))
	system.happiness.refresh()
	_check(worker.happiness == 60, "with a home: 60, got %d" % worker.happiness)
	worker.hunger = 10.0
	worker.is_cold = true
	worker.ill_days = 2
	system.happiness.refresh()
	_check(worker.happiness == 15, "hungry, cold and ill: 60 - 45 = 15, got %d" % worker.happiness)
	var texts := worker.happiness_reasons.map(func(reason: HappinessReason) -> String: return reason.line())
	_check(texts.has("Has a home +10") and texts.has("Hungry −20"), "reasons are listed: %s" % str(texts))


func _test_meals() -> void:
	var system := _system()
	var worker := _spawn(system)
	worker.record_meal(_bread)
	_check(_score(system, worker) == 30, "one meal says nothing yet")
	worker.record_meal(_bread)
	_check(_score(system, worker) == 25, "the same food twice: -5")
	worker.record_meal(_berries)
	_check(_score(system, worker) == 35, "two kinds: +5")
	worker.record_meal(_fish)
	_check(_score(system, worker) == 45, "three kinds: +15")
	for i in 4:
		worker.record_meal(_wheat)
	_check(worker.recent_meals.size() == _def.meals_remembered, "only the last 4 meals are kept")
	_check(_score(system, worker) == 25, "four wheat meals are no variety")


func _test_company() -> void:
	var system := _system()
	var worker := _spawn(system)
	worker.has_friend = true
	_check(_score(system, worker) == 35, "a friend: +5")
	worker.has_rival_at_work = true
	_check(_score(system, worker) == 30, "a rival at work: -5")


func _test_moments() -> void:
	var system := _system()
	var worker := _spawn(system)
	system._state.wish_granted.emit(worker.display_name)
	system._state.wish_granted.emit(worker.display_name)
	_check(_score(system, worker) == 40, "a granted wish: +10, once")
	system._state.clock.total_hours += _def.moment_hours + 1.0
	_check(_score(system, worker) == 30, "and it is forgotten after a while")


func _test_village_average() -> void:
	var system := _system()
	var first := _spawn(system)
	var second := _spawn(system)
	second.has_friend = true
	system.happiness.refresh()
	_check(HappinessSystem.average_of(system.workers) == 33, "average of 30 and 35, rounded")
	_check(system.happiness.unhappy_count() == 1, "only %s is below 35" % first.display_name)
	var reasons := HappinessSystem.common_reasons(system.workers)
	_check(reasons[0]["text"] == "Homeless" and reasons[0]["count"] == 2, "the worst reason comes first")


func _test_no_rules() -> void:
	var system := _system(GameRulesDef.new())
	var worker := _spawn(system)
	system.happiness.refresh()
	_check(worker.happiness == 50 and is_equal_approx(worker.work_speed_multiplier(), 1.0), "no rules: no moods")


func _score(system: WorkerSystem, worker: Worker) -> int:
	system.happiness.refresh()
	return worker.happiness


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", text)
