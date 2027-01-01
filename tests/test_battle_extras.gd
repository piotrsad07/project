extends SceneTree
## Battle extras: night and weather on arrows, cover beside walls and trees.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_battle_extras.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _sword: ResourceDef = load("res://data/resources/sword.tres")
var _raider: EnemyDef = load("res://data/enemies/raider.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_sky()
	_test_cover()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var combat: CombatSystem


func _world(people: int) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(30, 30), {} as Dictionary[ResourceDef, int])
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, load("res://data/terrain_catalog.tres")))
	world.combat = world.system.combat
	world.combat.rng.seed = 7
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(10 + i, 10))
		world.system.workers[i].age = 25
	return world


func _test_sky() -> void:
	var world := _world(1)
	world.combat.start_battle([_raider] as Array[EnemyDef], Vector2i(20, 20))
	var battle := world.combat.snapshot()
	_check(battle.arrow_penalty == 0.0 and battle.sky == "", "a fair day changes nothing (day 1, 06:00)")
	world.state.clock.total_hours = 2.0
	battle = world.combat.snapshot()
	_check(is_equal_approx(battle.arrow_penalty, world.combat.def.night_arrow_penalty), "arrows miss more at night")
	_check(battle.sky == "Night", "and the forecast says so")
	var copy := battle.copy(RandomNumberGenerator.new())
	_check(copy.arrow_penalty == battle.arrow_penalty and BattleForecast.of(battle).sky == "Night", "so does Simulate")


func _test_cover() -> void:
	var world := _world(1)
	world.combat.start_battle([_raider] as Array[EnemyDef], Vector2i(20, 20))
	var battle := world.combat.snapshot()
	var settler: Combatant = battle.defenders()[0]
	_check(battle.cover_of(settler) == 0.0, "no cover in the open")
	world.state.map.set_tile(settler.tile.x + 1, settler.tile.y, MapData.Tile.TREE)
	_check(is_equal_approx(battle.cover_of(settler), battle.def.tree_cover), "a tree beside them covers")
	battle.barriers[settler.tile + Vector2i.LEFT] = 100
	_check(is_equal_approx(battle.cover_of(settler), battle.def.wall_cover), "a wall covers more")
	var enemy: Combatant = battle.enemies()[0]
	world.state.map.set_tile(enemy.tile.x + 1, enemy.tile.y, MapData.Tile.TREE)
	_check(battle.cover_of(enemy) == 0.0, "only your own people")
	var open := CombatRules.hit_chance(battle.def, enemy, settler, true)
	settler.cover = battle.cover_of(settler)
	_check(CombatRules.hit_chance(battle.def, enemy, settler, true) < open, "and shots hit less")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
