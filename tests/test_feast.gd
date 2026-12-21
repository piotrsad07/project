extends SceneTree
## The harvest feast: offered only in autumn and once a year, costs food for every settler,
## fills them up, speeds work for a few days, survives saving, and has a button.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_feast.gd

var _failures: int = 0
var _def: FeastDef = load("res://data/feast.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")
var _resources: ResourceCatalog = load("res://data/resource_catalog.tres")
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	var state: GameState
	var system: WorkerSystem
	var feast: FeastService


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_season_and_food()
	_test_feast()
	_test_save()
	_test_button()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world(food: int) -> World:
	var world := World.new()
	var goods: Dictionary[ResourceDef, int] = {}
	if food > 0:
		goods[_berries] = food
	world.state = StateFactory.with_goods(MapData.new(20, 20), goods)
	world.state.clock = GameClock.new(_clock_def)
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.system.set_hunger_def(_hunger)
	for x in 2:
		var worker := world.system.spawn_worker_at(_unit, Vector2i(3 + x * 3, 3))
		worker.traits.clear()
		worker.hunger = 40.0
	world.feast = FeastService.new(_def, _hunger, _resources, world.system)
	return world


## Moves the clock to the first day of the given season of the given year.
func _go_to(state: GameState, season_id: StringName, year: int = 1) -> void:
	var catalog := _clock_def.season_catalog
	var days := (year - 1) * catalog.days_per_year()
	for season in catalog.seasons:
		if season.id == season_id:
			break
		days += season.length_days
	state.clock.total_hours = days * _clock_def.hours_per_day + 1.0


func _test_season_and_food() -> void:
	var world := _make_world(1000)
	_go_to(world.state, &"summer")
	_check(not world.feast.is_offered(world.state), "no feast in summer")
	_check(not world.state.execute(HoldFeastCommand.new(world.feast)), "command refused in summer")
	_go_to(world.state, &"autumn")
	_check(world.feast.is_offered(world.state), "offered in autumn")
	var poor := _make_world(1)
	_go_to(poor.state, &"autumn")
	_check(not poor.state.execute(HoldFeastCommand.new(poor.feast)), "refused without enough food")
	_check(poor.state.stockpile.total(_berries) == 1 and poor.state.last_feast_year == 0, "nothing changes when refused")


func _test_feast() -> void:
	var world := _make_world(1000)
	_go_to(world.state, &"autumn")
	var cost := world.feast.food_cost(world.state.stockpile)
	var meals := cost[_berries] * _berries.food_value * _hunger.hunger_per_food_value / _hunger.max_hunger
	_check(meals >= world.feast.meals_needed(), "the cost covers the meals")
	var guests: Array = []
	world.state.feast_held.connect(func(settlers: Array[Worker]) -> void: guests.assign(settlers))
	var speed := world.system.workers[0].work_speed_multiplier()
	_check(world.state.execute(HoldFeastCommand.new(world.feast)), "feast held")
	_check(world.state.stockpile.total(_berries) == 1000 - cost[_berries], "food spent")
	_check(world.system.workers[0].hunger == _hunger.max_hunger, "settlers are full")
	_check(guests.size() == 2, "feast_held lists the settlers")
	_check(is_equal_approx(world.system.workers[0].work_speed_multiplier(), speed * (1.0 + _def.work_speed_bonus)), "work is faster")
	_check(not world.state.execute(HoldFeastCommand.new(world.feast)), "only once a year")
	world.state.clock.total_hours += _def.bonus_days * _clock_def.hours_per_day
	world.system.tick(0.05)
	_check(not world.state.effects.has(FeastService.EFFECT_ID), "the bonus ends")
	_go_to(world.state, &"autumn", 2)
	_check(world.feast.is_offered(world.state), "offered again next year")


func _test_save() -> void:
	var ctx := SaveContext.new()
	ctx.resource_catalog = _resources
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	ctx.terrain_catalog = _terrain
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = _clock_def
	ctx.hunger_def = _hunger
	var session := GameSession.new()
	session.settings = load("res://data/default_map_settings.tres")
	session.state = GameState.new(MapGenerator.generate_world(session.settings, [WorldMap.START_CELL] as Array[Vector2i]))
	session.state.clock = GameClock.new(_clock_def)
	session.pathfinding = PathfindingService.new(session.state, _terrain)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, ctx.path_wear_def)
	session.state.last_feast_year = 1
	session.state.add_village_effect(FeastService.EFFECT_ID, Stats.WORK_SPEED, 0.15, 72.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveLoadService.to_dictionary(session, ctx)))
	var loaded := SaveLoadService.from_dictionary(data, ctx)
	_check(loaded != null and loaded.state.last_feast_year == 1, "the feast year is saved")
	_check(loaded != null and loaded.state.effects.has(FeastService.EFFECT_ID), "the bonus is saved")
	data.erase("feast")
	data.erase("effects")
	var old := SaveLoadService.from_dictionary(data, ctx)
	_check(old != null and old.state.last_feast_year == 0, "older saves load")


func _test_button() -> void:
	var world := _make_world(1000)
	_go_to(world.state, &"autumn")
	var note: VillageNeedsNote = load("res://ui/VillageNeedsNote.tscn").instantiate()
	root.add_child(note)
	var button := FeastButton.new()
	note.add_footer(button)
	button.setup(world.state, world.feast)
	_check(button.visible and note.visible and not button.disabled, "button shows in autumn")
	button.pressed.emit()
	_check(world.state.last_feast_year == 1 and not button.visible and not note.visible, "pressing holds the feast and hides it")
	note.queue_free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAILED: " + what)
