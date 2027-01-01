extends SceneTree
## Settler profiles: new workers get a gender, an age from the unit's range (19 to 24 for the
## starting worker), 1 or 2 different traits from data/trait_catalog.tres, and a name from the
## list of their gender. Eating records the last meal and the hours since it count up with game time.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_profile.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _traits: TraitCatalog = load("res://data/trait_catalog.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_data()
	_test_rolls()
	_test_names_match_gender()
	_test_trait_counts()
	_test_last_meal()
	_test_guess_gender()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	_check(_unit.min_age == 19 and _unit.max_age == 24, "starting workers are 19 to 24")
	_check(_unit.traits == _traits and _traits.traits.size() >= 6, "the worker unit uses the trait catalog")
	var ids := {}
	for item in _traits.traits:
		_check(item.id != &"" and not ids.has(item.id) and item.display_name != "", "trait '%s' has a unique id and a name" % item.id)
		ids[item.id] = true
	_check(_traits.find(&"strong") != null and _traits.find(&"nope") == null, "find() looks a trait up by id")
	_check(_unit.female_name_list != null and _unit.female_name_list.names.size() >= 20, "women have their own name list")
	for female_name in _unit.female_name_list.names:
		_check(not (female_name in _unit.name_list.names), "'%s' is only in the female list" % female_name)


func _test_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var genders := {}
	for i in 200:
		var worker := Worker.new(_unit, null, Vector2i.ZERO)
		WorkerProfiles.roll(worker, rng)
		genders[worker.gender] = true
		_check(worker.age >= 19 and worker.age <= 24, "age %d is in 19..24" % worker.age)
		_check(worker.traits.size() >= 1 and worker.traits.size() <= 2, "1 or 2 traits")
		if worker.traits.size() == 2:
			_check(worker.traits[0] != worker.traits[1], "two different traits")
	_check(genders.size() == 2, "both men and women appear")


func _test_names_match_gender() -> void:
	var state := GameState.new(MapData.new(20, 20))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	system.names.rng.seed = 7
	for i in 30:
		var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
		var list := _unit.female_name_list if worker.is_female() else _unit.name_list
		_check(worker.display_name.get_slice(" ", 0) in list.names, "%s has a name for their gender" % worker.display_name)


func _test_trait_counts() -> void:
	var unit: UnitDef = _unit.duplicate()
	unit.min_traits = 0
	unit.max_traits = 0
	_check(WorkerProfiles.roll_traits(unit, RandomNumberGenerator.new()).is_empty(), "max_traits 0 gives no traits")
	unit.min_traits = 10
	unit.max_traits = 10
	var opposed := _traits.traits.filter(func(item: TraitDef) -> bool: return item.opposite != &"").size()
	_check(WorkerProfiles.roll_traits(unit, RandomNumberGenerator.new()).size() == _traits.traits.size() - int(opposed / 2.0),
			"asking for more traits than exist gives each once, and one of each opposite pair")
	unit.traits = null
	_check(WorkerProfiles.roll_traits(unit, RandomNumberGenerator.new()).is_empty(), "no catalog, no traits")


func _test_last_meal() -> void:
	var worker := Worker.new(_unit, null, Vector2i.ZERO)
	_check(WorkerText.last_meal_text(worker) == "Nothing yet", "a new worker has eaten nothing yet")
	var hunger := HungerSystem.new(load("res://data/hunger.tres"), 10.0)
	var workers: Array[Worker] = [worker]
	hunger.tick(workers, 30.0)
	_check(worker.hours_since_meal < 0.0, "hours do not count before the first meal")
	worker.record_meal(_berries)
	_check(WorkerText.last_meal_text(worker) == "Berries, just now", "just ate: 'Berries, just now' (%s)" % WorkerText.last_meal_text(worker))
	hunger.tick(workers, 25.0)
	_check(WorkerText.last_meal_text(worker) == "Berries, 2 h ago", "25 s at 10 s per hour: 'Berries, 2 h ago' (%s)" % WorkerText.last_meal_text(worker))
	worker.age = 22
	_check(WorkerText.job_and_age_text(worker) == "%s, age 22" % WorkerText.profession_name(worker), "job and age text")


func _test_guess_gender() -> void:
	_check(WorkerProfiles.guess_gender(_unit, "Agnes") == Worker.Gender.FEMALE, "Agnes is a woman")
	_check(WorkerProfiles.guess_gender(_unit, "Agnes II") == Worker.Gender.FEMALE, "Agnes II is a woman")
	_check(WorkerProfiles.guess_gender(_unit, "Aldric") == Worker.Gender.MALE, "Aldric is a man")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)
