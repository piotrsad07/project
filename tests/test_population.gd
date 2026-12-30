extends SceneTree
## Population: the people counter, the homeless work penalty, newcomers, births (couple, free
## child bed, food, inherited passions), growing up, and saving the year counter.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_population.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _def: PopulationDef = load("res://data/population.tres")
var _passions: PassionCatalog = load("res://data/passion_catalog.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var population: PopulationSystem
	var meals: float = 1000.0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	_test_counter()
	_test_homeless_penalty()
	_test_newcomers()
	_test_births()
	_test_couples_sort_themselves()
	_test_inherited_passions()
	_test_growing_up()
	_test_save_year_days()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world(newcomer_chance: float, birth_chance: float) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.state.rules = _rules
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	var def := _def.duplicate() as PopulationDef
	def.newcomer_chance_per_day = newcomer_chance
	def.birth_chance_per_day = birth_chance
	world.population = PopulationSystem.new(def, world.state, world.system, _unit, func() -> float: return world.meals)
	world.population.rng.seed = 3
	return world


func _spawn(world: World, gender: Worker.Gender, age: int = 20) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, Vector2i(2, 16), gender)
	worker.age = age
	return worker


func _test_data() -> void:
	_check(_rules.happiness != null and _rules.happiness.homeless_points < 0, "game rules: being homeless lowers happiness")
	_check(_def.days_per_year > 0 and _def.birth_chance_per_day > 0.0, "population data is set")


func _test_counter() -> void:
	var world := _world(0.0, 0.0)
	_spawn(world, Worker.Gender.MALE)
	_spawn(world, Worker.Gender.FEMALE, 5)
	var summary := SettlementSummary.new()
	summary.setup(world.state, world.system, load("res://data/resource_catalog.tres"), load("res://data/hunger.tres"), 24)
	_check(summary.adults() == 1 and summary.children() == 1 and summary.homeless() == 2, "counter: 1 adult, 1 child, 2 homeless")


func _test_homeless_penalty() -> void:
	var world := _world(0.0, 0.0)
	world.state.rules = _rules.duplicate() as GameRulesDef   # the work penalty, if rules ask for one
	world.state.rules.homeless_work_multiplier = 0.8
	var worker := _spawn(world, Worker.Gender.MALE)
	world.system.settle_homeless()
	_check(is_equal_approx(worker.work_speed_multiplier(), 0.8), "a homeless worker works at 0.8x")
	world.state.add_building(_house, Vector2i(8, 4))
	_check(worker.home != null and is_equal_approx(worker.work_speed_multiplier(), 1.0), "with a home it works at full speed")


func _test_newcomers() -> void:
	var world := _world(1.0, 0.0)
	world.population.on_new_day()
	_check(world.system.workers.is_empty(), "no house, no newcomer")
	var house := world.state.add_building(_house, Vector2i(8, 4))
	world.population.on_new_day()
	_check(world.state.stranger != null and world.system.workers.is_empty(), "a stranger waits instead of joining")
	_welcome(world)
	world.population.on_new_day()
	_welcome(world)
	_check(world.system.workers_of(house).size() == 2, "welcomed strangers fill both adult beds (2)")
	world.population.on_new_day()
	_check(world.state.stranger != null and world.system.workers.size() == 2
			and not WelcomeStrangerCommand.new(world.system).is_valid(world.state),
			"a full house still gets a stranger, but no bed to welcome them to")
	var hungry := _world(1.0, 0.0)
	hungry.state.add_building(_house, Vector2i(8, 4))
	hungry.meals = 0.0
	hungry.population.on_new_day()
	_check(hungry.state.stranger != null, "strangers come even when food is low")


func _welcome(world: World) -> void:
	world.state.execute(WelcomeStrangerCommand.new(world.system))


func _couple(world: World) -> Array[Worker]:
	var house := world.state.add_building(_house, Vector2i(8, 4))
	var man := _spawn(world, Worker.Gender.MALE)
	var woman := _spawn(world, Worker.Gender.FEMALE)
	world.system.settle_homeless()
	_check(man.home == house and woman.home == house, "(setup) the couple lives together")
	return [man, woman]


func _test_births() -> void:
	var world := _world(0.0, 1.0)
	_couple(world)
	world.population.on_new_day()
	var kids := world.system.workers.filter(func(w: Worker) -> bool: return w.is_child())
	_check(kids.size() == 1 and kids[0].age == 0 and kids[0].home != null, "a couple with a free child bed has a baby (age 0, living at home)")
	world.population.on_new_day()
	_check(world.system.workers.filter(func(w: Worker) -> bool: return w.is_child()).size() == 1, "the child bed is full: no second baby")
	var two_men := _world(0.0, 1.0)
	two_men.state.add_building(_house, Vector2i(8, 4))
	_spawn(two_men, Worker.Gender.MALE)
	_spawn(two_men, Worker.Gender.MALE)
	two_men.system.settle_homeless()
	two_men.population.on_new_day()
	_check(two_men.system.workers.size() == 2, "two men have no baby")
	var poor := _world(0.0, 1.0)
	_couple(poor)
	poor.meals = 0.0
	poor.population.on_new_day()
	_check(poor.system.workers.size() == 2, "no food, no baby")


func _test_couples_sort_themselves() -> void:
	var world := _world(1.0, 1.0)
	var first := world.state.add_building(_house, Vector2i(8, 4))
	var man := _spawn(world, Worker.Gender.MALE)
	world.system.settle_homeless()
	var second := world.state.add_building(_house, Vector2i(14, 4))
	var woman := _spawn(world, Worker.Gender.FEMALE)
	world.system.settle_homeless()
	_check(woman.home == first, "a homeless woman moves in with the lone man (a couple) instead of the empty house")
	var second_man := _spawn(world, Worker.Gender.MALE)
	world.system.settle_homeless()
	_check(second_man.home == second, "a third settler takes the empty house")
	var third_man := _spawn(world, Worker.Gender.MALE)
	world.system.settle_homeless()
	_check(third_man.home == second, "with no couple to make, same gender may share a house")
	world.population.on_new_day()
	_check(world.system.workers.filter(func(w: Worker) -> bool: return w.is_child()).size() == 1 and man.home == first, "the couple has a child")
	_check(world.system.workers_of(second).filter(func(w: Worker) -> bool: return w.is_child()).is_empty(), "two men in a house: no baby")
	var lone := _world(1.0, 0.0)
	var home := lone.state.add_building(_house, Vector2i(8, 4))
	var woman2 := _spawn(lone, Worker.Gender.FEMALE)
	lone.system.settle_homeless()
	lone.population.on_new_day()
	_welcome(lone)
	var partner: Worker = lone.system.workers_of(home).filter(func(w: Worker) -> bool: return w != woman2)[0]
	_check(not partner.is_female(), "a newcomer joining a lone woman is a man")


func _test_inherited_passions() -> void:
	var world := _world(0.0, 1.0)
	var parents := _couple(world)
	var skills: SkillCatalog = _unit.skills
	for i in 5:
		parents[i % 2].skills.passions[skills.skills[i].id] = _passions.find(&"burning") if i % 2 == 0 else _passions.find(&"interested")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 20:
		var passions := WorkerProfiles.inherit_passions(parents[0], parents[1], 3, rng)
		_check(passions.size() == 3, "a child inherits 3 passions from 5 available")
		for skill_id in passions:
			_check(parents[0].skills.passions.has(skill_id) or parents[1].skills.passions.has(skill_id), "inherited from a parent's skills only")
	var none := WorkerProfiles.inherit_passions(_spawn(world, Worker.Gender.MALE), _spawn(world, Worker.Gender.FEMALE), 3, rng)
	_check(none.is_empty(), "parents without passions give none")
	world.population.on_new_day()
	var child: Worker = world.system.workers.filter(func(w: Worker) -> bool: return w.is_child())[0]
	_check(not child.skills.passions.is_empty() and child.skills.passions.size() <= 3, "a born child has inherited passions")


func _test_growing_up() -> void:
	var world := _world(0.0, 0.0)
	var house := world.state.add_building(_house, Vector2i(8, 4))
	var child := _spawn(world, Worker.Gender.MALE, _unit.adult_age - 1)
	world.system.settle_homeless()
	_check(child.is_child() and child.home == house, "(setup) a child in the child bed")
	for i in _def.days_per_year - 1:
		world.population.on_new_day()
	_check(child.is_child() and child.age == _unit.adult_age - 1, "still a child before the birthday")
	world.population.on_new_day()
	_check(not child.is_child() and child.age == _unit.adult_age, "one year of days later it is an adult")
	_check(child.home == house, "it moved from the child bed into an adult bed of the house")


func _test_save_year_days() -> void:
	var world := _world(0.0, 0.0)
	var worker := _spawn(world, Worker.Gender.MALE)
	worker.year_days = 7
	var saved := SaveWorkerSerializer.write_workers(world.system, world.state)
	_check(int(saved[0].get("year_days", -1)) == 7, "year_days is written with the worker")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
