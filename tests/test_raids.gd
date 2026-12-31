extends SceneTree
## Raids, the warning bell, palisades and gates: walls go up in a line, gates stop raiders but
## not settlers, raiders take goods or hack their way in, the bell sends people to arms or
## indoors, a simulation leaves the walls alone, and all of it survives a save.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_raids.gd

var _failures: int = 0
var _palisade: BuildingDef = load("res://data/buildings/palisade.tres")
var _gate: BuildingDef = load("res://data/buildings/gate.tres")
var _bell: BuildingDef = load("res://data/buildings/warning_bell.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _sword: ResourceDef = load("res://data/resources/sword.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _raider: EnemyDef = load("res://data/enemies/raider.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_wall_line()
	_test_gate()
	_test_loot()
	_test_breach_and_copy()
	_test_bell()
	_test_runaway()
	await _test_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var service: PathfindingService
	var raids: RaidSystem
	var combat: CombatSystem


func _world(people: int) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(30, 30), {_wood: 500})
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.service = PathfindingService.new(world.state, load("res://data/terrain_catalog.tres"))
	world.system = WorkerSystem.new(world.state, world.service)
	world.combat = world.system.combat
	world.raids = world.system.raids
	world.combat.rng.seed = 7
	world.raids.rng.seed = 7
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(14 + i, 15))
		world.system.workers[i].age = 25
	return world


func _run(world: World, until: Callable, seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not until.call():
		world.system.tick(0.1)
		world.system.move_workers(0.1)
		left -= 0.1


## Palisade all the way round the square from (10, 10) to (20, 20), but for `gap` (a gate).
func _wall_in(world: World, gap: Vector2i) -> void:
	for i in range(10, 21):
		for cell in [Vector2i(i, 10), Vector2i(i, 20), Vector2i(10, i), Vector2i(20, i)]:
			if cell != gap and world.state.building_at(cell) == null:
				world.state.add_building(_palisade, cell)


func _test_wall_line() -> void:
	var world := _world(1)
	var line := RoadLine.cells(Vector2i(3, 3), Vector2i(8, 7), true)
	_check(world.state.execute(PlaceWallLineCommand.new(_palisade, line)), "a line is placed")
	var sites := world.state.buildings.filter(func(b: PlacedBuilding) -> bool: return b.type == _palisade)
	_check(sites.size() == line.size(), "one site a tile, the corner too: %d of %d" % [sites.size(), line.size()])
	_check(sites.all(func(b: PlacedBuilding) -> bool: return not line.has(b.entrance_cell())), "no door on the line")
	var wall := world.state.add_building(_palisade, Vector2i(3, 15))
	_check(world.state.can_place(_palisade, wall.entrance_cell()), "a finished wall has no door to keep free")


func _test_gate() -> void:
	var world := _world(1)
	_wall_in(world, Vector2i(15, 10))
	world.state.add_building(_gate, Vector2i(15, 10))
	_check(world.service.connected(Vector2i(15, 15), Vector2i(2, 2)), "settlers walk through the gate")
	var shut := world.combat.enemy_service()
	_check(not shut.connected(Vector2i(15, 15), Vector2i(2, 2)), "raiders can't")
	world.state.remove_building(world.state.building_at(Vector2i(15, 10)))
	_check(shut.connected(Vector2i(15, 15), Vector2i(2, 2)), "until the gate is gone")


func _test_loot() -> void:
	var world := _world(0)
	var before := world.state.stockpile.total(_wood)
	world.combat.start_raid([_raider] as Array[EnemyDef], Vector2i(0, 5), Vector2i(8, 5))
	world.raids.raid = Raid.new()
	world.raids.raid.stage = Raid.Stage.ATTACKING
	var report := {}
	world.raids.raid_ended.connect(func(_raid: Raid, r: Dictionary) -> void: report.merge(r))
	_run(world, func() -> bool: return not world.combat.is_fighting(), 120.0)
	_check(report.get("loaded", 0) == 1, "the raider got away loaded")
	_check(world.state.stockpile.total(_wood) < before, "and the goods are gone")


func _test_breach_and_copy() -> void:
	var world := _world(0)
	_wall_in(world, Vector2i(-1, -1))
	var walls := world.state.buildings.size()
	world.combat.start_raid([_raider, _raider] as Array[EnemyDef], Vector2i(2, 2), Vector2i(15, 15))
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var copy := world.combat.battle.copy(dice)
	copy.simulate()
	_check(not copy.broken.is_empty(), "the simulated raiders break through")
	_check(copy.fighters.any(func(f: Combatant) -> bool: return f.loaded), "and load up")
	_check(world.state.buildings.size() == walls, "the real wall still stands")
	_check(not world.combat.enemy_service().connected(Vector2i(2, 2), Vector2i(15, 15)), "and still shuts them out")
	_run(world, func() -> bool: return world.state.buildings.size() < walls, 400.0)
	_check(world.state.buildings.size() == walls - 1, "in the live fight they hack one piece down")


func _test_bell() -> void:
	var world := _world(4)
	_check(not world.raids.ring(), "no bell, no alarm")
	world.state.add_building(_bell, Vector2i(15, 12))
	var armed: Worker = world.system.workers[0]
	var unarmed: Worker = world.system.workers[1]
	armed.weapon = _sword
	_check(world.state.execute(RingBellCommand.new(world.system)), "rung")
	_check(armed.has_post() and world.raids.mustered == [armed.settler_id], "the armed go to the bell")
	_check(unarmed.task is ShelterTask, "the unarmed take shelter")
	_run(world, func() -> bool: return false, 3.0)
	_check(unarmed.task is ShelterTask and armed.has_post(), "and stay at it")
	_check(world.state.execute(RingBellCommand.new(world.system)), "all clear")
	_run(world, func() -> bool: return false, 1.0)
	_check(not armed.has_post() and not unarmed.task is ShelterTask, "back to their lives")
	# A raid rings it, and the warning runs out into an attack.
	world.raids.start_raid("the hills", 3)
	_check(world.raids.alarm and world.raids.raid.stage == Raid.Stage.SIGHTED, "a sighting rings the bell")
	for hour in world.raids.def.warning_hours:
		world.raids.on_new_hour()
	_check(world.raids.raid != null and world.raids.raid.stage == Raid.Stage.ATTACKING, "then they arrive")
	_check(world.combat.enemies().size() == 3, "all three")
	world.combat.clear_enemies()
	_check(world.raids.raid == null and not world.raids.alarm, "the raid ends and the bell stops")


## Someone who runs from a raid stops fighting and hides, though the raid goes on.
func _test_runaway() -> void:
	var world := _world(4)
	world.state.add_building(_bell, Vector2i(15, 12))
	var coward: Worker = world.system.workers[0]
	coward.weapon = _sword
	world.combat.start_raid([_raider] as Array[EnemyDef], Vector2i(2, 2), Vector2i(25, 25))
	world.raids.ring()
	world.combat.order_attack([coward] as Array[Worker], world.combat.enemies()[0].id)
	_run(world, func() -> bool: return coward.task is FightTask, 5.0)
	for fighter in world.combat.battle.fighters:
		if fighter.worker == coward:
			fighter.morale = 0
			fighter.refuge = Worker.NO_POST
	_run(world, func() -> bool: return false, 1.0)
	_check(world.combat.is_fighting() and not coward.task is FightTask, "a runaway stops fighting")
	_check(coward.task is ShelterTask and not coward.has_post(), "and takes shelter")


func _test_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var system: WorkerSystem = main.worker_system
	system.raids.rng.seed = 7
	system.raids.start_raid("the hills", 3, "Grim")
	for hour in system.raids.def.warning_hours + system.raids.def.watch_hours:
		system.raids.on_new_hour()
	_check(system.combat.is_fighting(), "raiders on the real map")
	var path := "user://test_raids.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	var again: RaidSystem = loaded.worker_system.raids if loaded != null else null
	_check(again != null and again.raid != null and again.raid.leader == "Grim", "the raid is saved")
	_check(again != null and loaded.worker_system.combat.battle != null
			and loaded.worker_system.combat.battle.is_raid(), "and is still a raid")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
