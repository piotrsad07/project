extends SceneTree
## Simulate Battle, its forecast, retreating, morale and the banner: a forecast changes nothing,
## a simulation writes its result to the village, retreat costs goods and no lives, frightened
## settlers run unless the banner stands, and the scroll opens on the real map.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_battle_forecast.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _sword: ResourceDef = load("res://data/resources/sword.tres")
var _bow: ResourceDef = load("res://data/resources/bow.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _raider: EnemyDef = load("res://data/enemies/raider.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_forecast_and_simulate()
	_test_retreat()
	_test_banner()
	_test_nerve()
	await _test_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var combat: CombatSystem
	var raids: RaidSystem


func _world(people: int) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(30, 30), {_wood: 500})
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, load("res://data/terrain_catalog.tres")))
	world.combat = world.system.combat
	world.raids = world.system.raids
	world.combat.rng.seed = 7
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(14 + i, 15))
		world.system.workers[i].age = 25
	return world


func _raid(world: World, raiders: int) -> void:
	var kinds: Array[EnemyDef] = []
	for i in raiders:
		kinds.append(_raider)
	world.combat.start_raid(kinds, Vector2i(2, 15), Vector2i(20, 15))
	world.raids.raid = Raid.new()
	world.raids.raid.stage = Raid.Stage.ATTACKING


func _test_forecast_and_simulate() -> void:
	var world := _world(6)
	for worker in world.system.workers:
		worker.weapon = _sword
	_raid(world, 2)
	var dice_state := world.combat.rng.state
	var started := Time.get_ticks_msec()
	var forecast := BattleForecast.of(world.combat.snapshot())
	print("forecast took %d ms" % (Time.get_ticks_msec() - started))
	_check(forecast.runs >= world.combat.def.forecast_min_runs, "enough practice fights ran")
	_check(forecast.armed == 6 and forecast.enemies == 2, "both sides counted")
	_check(forecast.win_percent > 50, "six swords beat two raiders")
	_check(world.combat.is_fighting() and world.combat.rng.state == dice_state, "nothing real happened")
	_check(world.system.workers.all(func(w: Worker) -> bool: return w.health == 100), "nobody was hurt")
	var reports: Array[Dictionary] = []
	world.combat.battle_ended.connect(func(report: Dictionary) -> void: reports.append(report))
	_check(world.state.execute(SimulateBattleCommand.new(world.system)), "simulate")
	_check(not world.combat.is_fighting() and world.raids.raid == null, "the raid is over")
	_check(reports.size() == 1 and reports[0]["enemies_killed"] + reports[0]["enemies_fled"] == 2, "one report")
	_check(world.system.workers.all(func(w: Worker) -> bool: return not w.task is FightTask), "back to their lives")


func _test_retreat() -> void:
	var world := _world(4)
	var wood := world.state.stockpile.total(_wood)
	_raid(world, 2)
	_check(world.state.execute(RetreatCommand.new(world.system)), "retreat")
	_check(not world.combat.is_fighting() and world.raids.raid == null, "the raiders are gone")
	_check(world.state.stockpile.total(_wood) < wood, "with goods")
	_check(world.system.workers.size() == 4, "and nobody died")


func _test_banner() -> void:
	var world := _world(2)
	var first := world.system.workers[0]
	var second := world.system.workers[1]
	first.weapon = _bow
	_check(world.state.execute(SetBannerCommand.new(world.system, first, true)), "takes the banner")
	_check(first.carries_banner and first.weapon == null, "a two-handed weapon goes back")
	_check(not GearSystem.can_set(world.state, first, GearSystem.SHIELD, load("res://data/resources/shield.tres")), "no shield")
	world.state.execute(SetBannerCommand.new(world.system, second, true))
	_check(second.carries_banner and not first.carries_banner, "only one banner")


func _test_nerve() -> void:
	for with_banner: bool in [false, true]:
		var world := _world(6)
		world.system.workers[5].carries_banner = with_banner
		_raid(world, 1)
		var battle := world.combat.snapshot()
		for fighter in battle.fighters:
			fighter.engaged = true
		var friends := battle.defenders()
		for i in 3:
			friends[i].health = 0
			battle._beat(friends[i])
		battle.step(0.1)
		if not with_banner:
			_check(friends[3].fleeing or friends[3].fled, "three fallen friends break a settler")
		else:
			_check(not friends[3].fleeing and not friends[3].fled, "the banner holds them")
		if with_banner:
			friends[5].health = 0
			battle._beat(friends[5])
			battle.step(0.1)
			_check(friends[3].fleeing or friends[3].fled, "the banner falls and they run")


func _test_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var system: WorkerSystem = main.worker_system
	system.raids.rng.seed = 7
	system.raids.start_raid("the hills", 3)
	for hour in system.raids.def.warning_hours + system.raids.def.watch_hours:
		system.raids.on_new_hour()
	main.popups.show_due_forecast()
	var scroll: ForecastScroll = main.forecast_scroll
	_check(scroll.is_open() and main.game_state.clock.paused, "the scroll opens and pauses")
	scroll.simulate_button().pressed.emit()
	_check(not scroll.is_open() and not system.combat.is_fighting(), "Simulate settles it")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
