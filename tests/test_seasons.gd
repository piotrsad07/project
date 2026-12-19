extends SceneTree
## Seasons: the catalog, the SeasonService maths (year wrap, no-catalog fallback) and the clock's
## season_changed signal and describe_with_season.
## Run: Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_seasons.gd

var _failures: int = 0
var _catalog: SeasonCatalog = load("res://data/season_catalog.tres")
var _def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	_test_catalog()
	_test_service()
	_test_no_catalog()
	_test_clock()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_catalog() -> void:
	_check(_catalog.seasons.size() == 4, "four seasons")
	_check(_catalog.find(&"autumn") != null and _catalog.find(&"autumn").display_name == "Autumn", "find by id")
	_check(_catalog.find(&"nope") == null, "unknown id gives null")
	_check(_catalog.index_of(_catalog.find(&"winter")) == 3, "winter is index 3")
	_check(_catalog.index_of(null) == -1, "null has no index")
	_check(_catalog.days_per_year() == 12, "a year is 12 days")
	_check(_catalog.find(&"winter").growth_multiplier == 0.0, "nothing grows in winter")


func _test_service() -> void:
	var service := SeasonService.new(_catalog, 24)
	_check(service.has_seasons(), "has seasons")
	_check(service.season_at(6.0).id == &"spring" and service.day_in_season_at(6.0) == 1, "start is spring day 1")
	_check(service.season_at(24.0 * 2 + 6.0).id == &"spring" and service.day_in_season_at(24.0 * 2 + 6.0) == 3, "day 3 is spring day 3")
	_check(service.season_at(24.0 * 3).id == &"summer" and service.day_in_season_at(24.0 * 3) == 1, "day 4 starts summer")
	_check(service.season_index_at(24.0 * 9) == 3, "day 10 is winter")
	_check(service.season_at(24.0 * 12).id == &"spring" and service.year_at(24.0 * 12) == 2, "day 13 is spring of year 2")
	_check(service.year_at(24.0 * 12 - 0.5) == 1, "just before is still year 1")
	_check(service.season_at(24.0 * 25).id == &"spring" and service.year_at(24.0 * 25) == 3, "year 3 wraps again")
	_check(is_equal_approx(service.growth_multiplier_at(24.0 * 3), 1.2), "summer grows x1.2")
	_check(service.growth_multiplier_at(24.0 * 10) == 0.0, "winter grows x0")


func _test_no_catalog() -> void:
	for catalog in [null, SeasonCatalog.new()]:
		var service := SeasonService.new(catalog, 24)
		_check(not service.has_seasons(), "no seasons without a catalog")
		_check(service.season_at(100.0) == null and service.season_index_at(100.0) == -1, "season is null")
		_check(service.growth_multiplier_at(100.0) == 1.0, "growth x1")
		_check(service.year_at(1000.0) == 1, "year 1")
		_check(service.day_in_season_at(48.0) == 3, "day number")
	var plain := GameClockDef.new()
	var clock := GameClock.new(plain)
	_check(clock.season() == null and clock.describe_with_season() == clock.describe(), "clock without seasons describes plainly")
	_check(clock.growth_multiplier() == 1.0 and clock.year() == 1, "and grows x1")


func _test_clock() -> void:
	var clock := GameClock.new(_def)
	_check(clock.describe_with_season() == "Spring, Day 1, 06:00", "starts Spring, Day 1 (%s)" % clock.describe_with_season())
	_check(clock.describe() == "Day 1, 06:00", "describe is unchanged")
	var seen: Array[StringName] = []
	clock.season_changed.connect(func(season: SeasonDef) -> void: seen.append(season.id))
	clock.advance(24.0 * 10.0)   # one more day
	_check(clock.describe_with_season() == "Spring, Day 2, 06:00", "Spring, Day 2 (%s)" % clock.describe_with_season())
	_check(seen.is_empty(), "no season change yet")
	for i in range(11):
		clock.advance(24.0 * 10.0)
	# 12 days passed in total: day 13, 06:00 = year 2 spring.
	_check(seen == [&"summer", &"autumn", &"winter", &"spring"], "one signal per season in order (%s)" % [seen])
	_check(clock.year() == 2 and clock.season().id == &"spring", "year 2 spring")
	clock.advance(24.0 * 10.0 * 3)   # a big jump over a whole season
	_check(seen.size() == 5 and seen[-1] == &"summer", "a jump across a boundary still signals once")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
