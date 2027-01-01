extends SceneTree
## Battle extras: night and weather on arrows, cover beside walls and trees,
## friends, brave and cowardly settlers, the drill on a day of rest, and stakes.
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
	_test_friends()
	_test_nerve()
	_test_drill()
	_test_stakes()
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


func _test_friends() -> void:
	var world := _world(3)
	var social := SocialSystem.new(load("res://data/social.tres"), world.state, world.system)
	var workers := world.system.workers
	social.add_affinity(workers[0], workers[1], 1000.0)
	world.combat.start_battle([_raider] as Array[EnemyDef], Vector2i(20, 20))
	var battle := world.combat.snapshot()
	var own := battle.defenders()
	for fighter in own:
		fighter.engaged = true
	_check(own[0].friends == [own[1].id] and own[2].friends.is_empty(), "friends are known on the field")
	_check(battle._friend_near(own[0]) and not battle._friend_near(own[2]), "a friend beside them helps")
	var before := [own[0].morale, own[2].morale]
	own[1].dead = true
	battle._shake(own[1])
	_check(before[0] - own[0].morale == before[1] - own[2].morale + battle.def.friend_lost_morale,
			"losing a friend hurts more")


func _test_nerve() -> void:
	var world := _world(1)
	var worker: Worker = world.system.workers[0]
	var usual := Combatant.for_worker(worker, world.combat.def).morale
	worker.traits = [load("res://data/traits/brave.tres")] as Array[TraitDef]
	_check(Combatant.for_worker(worker, world.combat.def).morale > usual, "the brave have more nerve")
	worker.traits = [load("res://data/traits/cowardly.tres")] as Array[TraitDef]
	_check(Combatant.for_worker(worker, world.combat.def).morale < usual, "cowards less")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var both := false
	for i in 500:
		var ids := WorkerProfiles.roll_traits(_unit, rng).map(func(t: TraitDef) -> StringName: return t.id)
		both = both or ids.has(&"brave") and ids.has(&"cowardly")
	_check(not both, "nobody is both")


func _test_drill() -> void:
	var world := _world(2)
	var armed: Worker = world.system.workers[0]
	armed.weapon = _sword
	var melee: SkillDef = _unit.skills.skills.filter(func(s: SkillDef) -> bool: return s.id == &"melee")[0]
	var rule: CharterRuleDef = load("res://data/charter/rest_day.tres")
	world.combat.drill()
	_check(armed.skills.xp_of(melee) == 0.0, "no drill without the rest day rule")
	world.state.rules.life = load("res://data/life.tres")
	world.state.life.charter.append(rule.id)
	world.state.clock.total_hours = 24.0 * (rule.rest_every_days - 1) + 1.0
	world.combat.drill()
	_check(armed.skills.xp_of(melee) > 0.0, "the armed drill on a rest day")
	_check(world.system.workers[1].skills.xp_of(melee) == 0.0, "the unarmed don't")


func _test_stakes() -> void:
	var stakes: BuildingDef = load("res://data/buildings/stakes.tres")
	var world := _world(1)
	var cell := Vector2i(20, 20)
	var built := world.state.add_building(stakes, cell)
	_check(built != null and world.system.combat.enemy_service().is_walkable(cell), "stakes block nobody")
	world.combat.start_raid([_raider] as Array[EnemyDef], cell, Vector2i(5, 5))
	var battle := world.combat.snapshot()
	var copy := battle.copy(RandomNumberGenerator.new())
	copy.step(0.1)
	_check(copy.enemies()[0].health == _raider.health - stakes.trap_damage, "a raider on a stake is hurt")
	_check(copy.traps.is_empty() and world.state.building_at(cell) != null, "a practice fight keeps the village's")
	world.combat.tick(0.1)
	_check(world.state.building_at(cell) == null, "and the real one uses it up")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
