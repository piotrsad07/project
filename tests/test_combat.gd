extends SceneTree
## Fights (joining, hitting, arrows, orders, formations, death, injuries, simulation on a
## copy), health, bleeding, healing, and saving in the middle of a fight.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_combat.gd

var _failures: int = 0
var _hut: BuildingDef = load("res://data/buildings/healers_hut.tres")
var _herbs: ResourceDef = load("res://data/resources/herbs.tres")
var _sword: ResourceDef = load("res://data/resources/sword.tres")
var _bow: ResourceDef = load("res://data/resources/bow.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _raider: EnemyDef = load("res://data/enemies/raider.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_raider_key_is_free()
	_test_injury_and_healing()
	_test_bleeding()
	_test_death()
	_test_fight()
	_test_orders()
	_test_simulation()
	_test_raider_key_arms()
	await _test_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var combat: CombatSystem


func _world(people: int, goods: Dictionary[ResourceDef, int] = {}) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(30, 30), goods)
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, load("res://data/terrain_catalog.tres")))
	world.combat = world.system.combat
	world.combat.rng.seed = 7
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(10 + i, 10))
		world.system.workers[i].age = 25
	return world


## Ticks until the enemies are gone (or the time is up).
func _fight(world: World, seconds: float = 300.0) -> void:
	var left := seconds
	while left > 0.0 and world.combat.is_fighting():
		world.system.tick(0.1)
		world.system.move_workers(0.1)
		left -= 0.1


func _test_raider_key_is_free() -> void:
	var key: InputEvent = InputMap.action_get_events(&"debug_raider")[0]
	for action in InputMap.get_actions():
		if action != &"debug_raider" and not String(action).begins_with("ui_"):
			_check(not InputMap.action_has_event(action, key), "the raider key is not also " + action)


func _test_injury_and_healing() -> void:
	var world := _world(1)
	var worker: Worker = world.system.workers[0]
	var work := worker.work_speed_multiplier()
	var walk := worker.walker.speed
	world.combat.hurt(worker, 50)
	_check(worker.health == 50 and WorkerText.health_text(worker) == "Injured", "below 60 is injured")
	_check(is_equal_approx(worker.work_speed_multiplier(), work * world.combat.def.injured_work_multiplier), "slower work")
	_check(is_equal_approx(worker.walker.speed, walk * world.combat.def.injured_walk_multiplier), "slower walk")
	world.combat.on_new_day()
	_check(worker.health == 60 and WorkerText.health_text(worker) == "", "a night heals 10")
	_check(is_equal_approx(worker.work_speed_multiplier(), work), "and the speed is back")
	world.combat.hurt(worker, 500)
	_check(worker.health == 1 and world.system.workers.size() == 1, "one of the last 3 adults can't die")


func _test_bleeding() -> void:
	var alone := _world(1)
	var worker: Worker = alone.system.workers[0]
	alone.combat.start_bleeding(worker)
	for hour in 20:
		alone.combat.on_new_hour()
	_check(worker.is_bleeding() and worker.health == 100 - 20 * 3, "it never closes by itself")

	var cared := _world(2, {_herbs: 5} as Dictionary[ResourceDef, int])
	var illness := IllnessSystem.new(load("res://data/illness.tres"), cared.state, cared.system)
	cared.combat.healers = illness
	cared.state.execute(AssignWorkerCommand.new(cared.system.workers[0], cared.state.add_building(_hut, Vector2i(4, 4))))
	var patient: Worker = cared.system.workers[1]
	cared.combat.start_bleeding(patient)
	cared.combat.on_new_hour()
	_check(not patient.is_bleeding() and patient.health == 97, "a healer stops it within an hour")
	_check(cared.state.stockpile.total(_herbs) == 4, "for one herb")


func _test_death() -> void:
	var world := _world(5)
	var victim: Worker = world.system.workers[0]
	victim.weapon = _sword
	var graves := world.state.life.memorials.size()
	world.combat.hurt(victim, 500)
	_check(world.system.workers.size() == 4 and not world.system.workers.has(victim), "0 health kills")
	_check(world.state.life.memorials.size() == graves + 1, "and leaves a memorial")
	_check(victim.weapon == null, "their weapon goes back to the stores")


func _test_fight() -> void:
	var results: Array = []
	for run in 2:
		var world := _world(6)
		for worker in world.system.workers:
			worker.weapon = _sword
		world.system.workers[0].weapon = _bow
		world.system.workers[0].ammo_count = 20
		var reports: Array = []
		world.combat.battle_ended.connect(func(report: Dictionary) -> void: reports.append(report))
		world.combat.start_battle([_raider] as Array[EnemyDef], Vector2i(10, 17))
		_fight(world)
		_check(not world.combat.is_fighting() and reports.size() == 1, "the fight ends")
		if reports.is_empty():
			return
		_check(reports[0]["enemies_killed"] == 1, "six beat one raider")
		_check(world.system.workers.all(func(w: Worker) -> bool: return not w.task is FightTask), "and go back to their life")
		_check(reports[0]["arrows_used"] == 20 - world.system.workers[0].ammo_count, "arrows are counted")
		results.append(world.system.workers.map(func(w: Worker) -> Array: return [w.health, w.ammo_count]))
	_check(results[0] == results[1], "the same seed gives the same fight")
	var calm := _world(1)
	calm.combat.start_battle([_raider] as Array[EnemyDef], Vector2i(25, 25))
	calm.system.tick(0.1)
	_check(not calm.system.workers[0].task is FightTask, "a far enemy does not stop their work")


func _test_orders() -> void:
	var world := _world(5)
	var two: Array[Worker] = [world.system.workers[0], world.system.workers[1]]
	_check(world.state.execute(SetBattleOrderCommand.new(world.system, two, true, &"loose")), "orders are given")
	_check(two[0].charge and two[0].formation == &"loose", "and kept")
	world.state.execute(MarchCommand.new(world.system, two, Vector2i(20, 20)))
	_check((two[0].post - two[1].post).abs() == Vector2i(2, 0) or (two[0].post - two[1].post).abs() == Vector2i(0, 2),
			"a loose line leaves a gap")
	for worker in world.system.workers:
		worker.weapon = _sword
	world.combat.start_battle([_raider] as Array[EnemyDef], Vector2i(2, 2))
	var enemy: Combatant = world.combat.enemies()[0]
	var attack := AttackCommand.new(world.system, two, enemy.id)
	_check(world.state.execute(attack) and attack.sent == 2 and two[0].task is FightTask, "sent to attack")
	world.state.execute(ReleasePostCommand.new(two))
	_check(not two[0].has_post() and two[0].task is FightTask, "releasing does not end the fight for them")
	_fight(world)
	_check(not world.combat.is_fighting(), "and it ends")


func _test_simulation() -> void:
	var world := _world(6)
	for worker in world.system.workers:
		worker.weapon = _sword
		worker.charge = true
	world.combat.start_battle([_raider, _raider] as Array[EnemyDef], Vector2i(10, 14))
	world.system.tick(0.1)
	var before := world.system.workers.map(func(w: Worker) -> Array: return [w.health, w.tile])
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var result := world.combat.battle.copy(dice)
	result.simulate()
	_check(result.is_over(), "a copy fights to the end")
	_check(before == world.system.workers.map(func(w: Worker) -> Array: return [w.health, w.tile]), "without touching the village")
	_check(world.combat.is_fighting() and world.combat.enemies().size() == 2, "or the live fight")
	world.combat.apply_result(result)
	_check(not world.combat.is_fighting(), "applying it ends the fight")


func _test_raider_key_arms() -> void:
	var world := _world(6)
	world.system.workers[0].weapon = _sword
	var command := ToggleDummyRaiderCommand.new(world.system, Vector2i(10, 20))
	_check(world.state.execute(command) and world.combat.is_fighting(), "the raider key starts a fight")
	var armed := world.system.workers.filter(func(w: Worker) -> bool: return w.weapon != null).size()
	_check(armed == 1 + world.combat.def.test_armed and world.system.workers[0].weapon == _sword,
			"and arms a few unarmed settlers")


func _test_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var system: WorkerSystem = main.worker_system
	var worker: Worker = system.workers[0]
	_check(system.combat.healers == main.illness, "the healer is wired in")
	system.combat.hurt(worker, 45)
	system.combat.start_bleeding(worker)
	worker.scars.append(&"limp")
	worker.charge = true
	_check(OverheadNeeds.of(worker).has(OverheadNeeds.Need.BLEEDING), "a drop shows over the head")
	main.worker_selector.select(worker)
	await process_frame
	var event: InputEventKey = InputMap.action_get_events(&"debug_raider")[0].duplicate()
	event.pressed = true
	system.combat.start_battle(system.combat.def.test_raiders, worker.tile + Vector2i(8, 0))
	await process_frame
	var path := "user://test_combat.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	var again: Worker = loaded.worker_system.worker_by_id(worker.settler_id) if loaded != null else null
	_check(again != null and again.health == 55 and again.bleed_hours == 0, "health and bleeding are saved")
	_check(again != null and again.scars.has(&"limp") and again.charge, "scars and orders too")
	_check(loaded != null and loaded.worker_system.combat.enemies().size() == 3, "and the raiders")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main._unhandled_input(event)
	_check(not system.combat.is_fighting(), "the key takes them away")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
