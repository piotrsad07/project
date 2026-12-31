extends SceneTree
## The bandit camp: it is founded far away, an armed settler sent there starts the fight, the
## guards stay put, winning brings the loot home, the leader remembers, prisoners are talked
## round and recruited, riders charge, and it all survives a save.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_camps.gd

var _failures: int = 0
var _lockup: BuildingDef = load("res://data/buildings/lockup.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _sword: ResourceDef = load("res://data/resources/sword.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_camp_and_fight()
	_test_prison()
	_test_charge()
	await _test_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var camps: CampSystem
	var combat: CombatSystem


func _world(people: int) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(70, 70), {_wood: 100, _bread: 100})
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var service := PathfindingService.new(world.state, load("res://data/terrain_catalog.tres"))
	world.system = WorkerSystem.new(world.state, service)
	world.combat = world.system.combat
	world.camps = world.system.camps
	world.combat.rng.seed = 5
	world.camps.rng.seed = 5
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(5 + i, 6))
		world.system.workers[i].age = 25
	return world


func _run(world: World, until: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not until.call():
		world.system.tick(0.1)
		world.system.move_workers(0.1)
		left -= 0.1


func _test_camp_and_fight() -> void:
	var world := _world(8)
	var bandits := world.state.bandits
	_check(world.camps.found_camp(), "a camp is founded")
	var home: Vector2i = world.system.raids.village_door()
	_check(bandits.has_camp() and Battle.tiles_apart(home, bandits.camp) >= 20, "far from the village")
	_check(bandits.leader != "" and bandits.garrison.size() == world.camps.def.size_min, "a named leader and men")
	_run(world, func() -> bool: return world.combat.is_fighting(), 3.0)
	_check(not world.combat.is_fighting(), "nobody sent, no fight")
	for worker in world.system.workers:
		worker.weapon = _sword
	world.system.march(world.system.workers.duplicate(), bandits.camp)
	_run(world, func() -> bool: return world.combat.is_fighting(), 200.0)
	_check(world.combat.is_fighting() and world.combat.battle.guard_tile == bandits.camp, "arriving starts the fight")
	var wood := world.state.stockpile.total(_wood)
	var forecast := BattleForecast.of(world.combat.snapshot())
	_check(forecast.enemies == bandits.garrison.size(), "the forecast sees the garrison")
	bandits.chest["wood"] = 7
	bandits.chest["silver"] = 5
	world.combat.def = world.combat.def.duplicate()
	for enemy in world.combat.enemies():
		enemy.health = 1
	world.combat.simulate_now()
	_check(not bandits.has_camp() and bandits.burned == 1, "the camp falls")
	_check(world.state.stockpile.total(_wood) == wood + 7, "the stolen wood comes home")
	_check(world.state.treasury.silver == world.camps.def.chest_silver + 5, "and the silver")
	_check(world.camps.is_quiet(), "no raids for a while")


func _test_prison() -> void:
	var world := _world(5)
	var bandits := world.state.bandits
	world.camps.def = world.camps.def.duplicate()
	world.camps.def.surrender_chance = 1.0
	var enemy := Combatant.for_enemy(load("res://data/enemies/raider.tres"), 1, Vector2i(1, 1))
	world.combat.enemy_beaten.emit(enemy)
	_check(bandits.prisoners.is_empty(), "no Lockup, no prisoner")
	var lockup := world.state.add_building(_lockup, Vector2i(10, 10))
	for i in 4:
		world.state.add_building(_house, Vector2i(20 + i * 5, 10))
	world.combat.enemy_beaten.emit(enemy)
	_check(bandits.prisoners.size() == 1, "one gives up")
	_check(world.state.execute(AssignWorkerCommand.new(world.system.workers[0], lockup)), "a guard is assigned")
	_check(not world.state.execute(RecruitPrisonerCommand.new(world.system, 0)), "not talked round yet")
	for day in 6:
		world.camps.on_new_day()
		bandits.camp = BanditState.NO_CAMP
	_check(bandits.prisoners[0]["willing"] >= 1.0, "the guard talks them round")
	var panel := BuildingPanel.new()
	root.add_child(panel)
	panel.setup(world.state, world.system)
	panel.show_building(lockup)
	_check(panel.find_child("Recruit0", true, false) != null, "the panel offers to recruit")
	panel.free()
	var people := world.system.workers.size()
	_check(world.state.execute(RecruitPrisonerCommand.new(world.system, 0)), "recruited")
	_check(world.system.workers.size() == people + 1 and bandits.prisoners.is_empty(), "and is a settler")
	world.combat.enemy_beaten.emit(enemy)
	_check(world.state.execute(ReleasePrisonerCommand.new(world.system, 0)) and bandits.released == 1, "release is remembered")


func _test_charge() -> void:
	var world := _world(1)
	var def := world.combat.def
	var damage := func(mounted: bool) -> int:
		world.combat.rng.seed = 11
		var battle := Battle.new(def, world.state.map, PathfindingService.new(world.state,
				load("res://data/terrain_catalog.tres")), world.combat.rng)
		var rider := Combatant.for_enemy(load("res://data/enemies/raider.tres"), 1, Vector2i(3, 3))
		rider.mounted = mounted
		rider.melee = 150
		var foe := Combatant.for_enemy(load("res://data/enemies/raider.tres"), 2, Vector2i(4, 3))
		foe.shield = null
		foe.defence = 0
		while foe.health == 70:
			battle._attack(rider, foe)
		return 70 - foe.health
	var on_foot: int = damage.call(false)
	var charging: int = damage.call(true)
	_check(charging >= on_foot * 2 - 1, "a charge hits twice as hard: %d against %d" % [charging, on_foot])


func _test_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var system: WorkerSystem = main.worker_system
	system.camps.rng.seed = 7
	_check(system.camps.found_camp(), "a camp on the real map")
	var bandits: BanditState = main.game_state.bandits
	bandits.prisoners.append({"name": "Wat", "kind": "raider", "willing": 0.4})
	bandits.chest["wood"] = 3
	var worker: Worker = system.workers[0]
	worker.weapon = _sword
	worker.post = bandits.camp
	worker.tile = bandits.camp + Vector2i(2, 0)
	system.camps.tick()
	_check(system.combat.is_fighting(), "the fight starts")
	await process_frame
	main.popups.show_due_forecast()
	_check(main.forecast_scroll.is_open() and not main.forecast_scroll.retreat_button().visible, "the forecast opens")
	var path := "user://test_camps.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	_check(loaded != null and loaded.state.bandits.to_dictionary() == bandits.to_dictionary(), "the bandits are saved")
	_check(loaded != null and loaded.worker_system.combat.battle != null
			and loaded.worker_system.combat.battle.guard_tile == bandits.camp, "still a camp fight")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
