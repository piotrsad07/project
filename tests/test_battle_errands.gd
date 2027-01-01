extends SceneTree
## The hidden bandit camp (footprints, a scout), raiders taking animals, packed meals, carrying
## the wounded and escorting a family.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_battle_errands.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_camp()
	_test_pen_raid()
	_test_wounded()
	_test_ration()
	_test_escort()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var stories: LifeStories


func _world(people: int) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(70, 70), {_wood: 100, _bread: 100})
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var service := PathfindingService.new(world.state, load("res://data/terrain_catalog.tres"))
	world.system = WorkerSystem.new(world.state, service)
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	world.system.camps.rng.seed = 5
	world.system.combat.rng.seed = 5
	world.stories.expeditions.rng.seed = 5
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(5 + i, 6))
		world.system.workers[i].age = 25
	return world


func _test_camp() -> void:
	var world := _world(5)
	var bandits := world.state.bandits
	var camps := world.system.camps
	var expeditions := world.stories.expeditions
	_check(camps.found_camp() and not bandits.found, "a new camp is hidden")
	_check(camps.trail_cells().is_empty(), "no footprints before a raid")
	var raid := Raid.new()
	raid.leader = bandits.leader
	camps._on_raid_ended(raid, {})
	var trail := camps.trail_cells()
	_check(not trail.is_empty() and Battle.tiles_apart(trail[-1], bandits.camp) <= camps.def.approach_tiles,
			"footprints lead to within sight of the camp")
	var saved := bandits.to_dictionary()
	var loaded := BanditState.new()
	loaded.read(saved)
	_check(not loaded.found and loaded.trail_until == bandits.trail_until, "hidden camp survives a save")
	saved.erase("found")
	loaded.read(saved)
	_check(loaded.found, "an older save shows its camp")
	var first := world.system.workers[0].settler_id
	var two := [first, world.system.workers[1].settler_id]
	_check(expeditions.blocked_reason(two, bandits.camp, ExpeditionSystem.CAMP) != "", "only one scout")
	var command := SendExpeditionCommand.new(world.stories, [first], bandits.camp, ExpeditionSystem.CAMP)
	_check(world.state.execute(command), "a scout sets off")
	expeditions.def = expeditions.def.duplicate()
	expeditions.def.risk_base = 0.0
	expeditions.def.risk_per_day = 0.0
	_check(expeditions.parties[0]["back"] > world.state.clock.total_hours, "the scout is away a while")
	expeditions.parties[0]["back"] = world.state.clock.total_hours
	expeditions._on_hour_changed()
	_check(bandits.found and camps.trail_cells().is_empty(), "the scout finds the camp")
	bandits.found = false
	world.system.workers[0].tile = bandits.camp + Vector2i(2, 0)
	camps.tick()
	_check(bandits.found, "walking up to the camp finds it")


func _test_pen_raid() -> void:
	var world := _world(5)
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var coop: BuildingDef = load("res://data/buildings/chicken_coop.tres")
	world.state.add_building(house, Vector2i(30, 30))
	var pen := world.state.add_building(coop, Vector2i(40, 30))
	var raids := world.system.raids
	raids.def = raids.def.duplicate()
	raids.def.pen_raid_chance = 1.0
	raids.def.warning_hours = 0
	raids.def.watch_hours = 0
	raids.rng.seed = 3
	var count := pen.herd.count
	var stolen := [0]
	raids.raid_ended.connect(func(_raid: Raid, report: Dictionary) -> void: stolen[0] = report["animals"])
	_check(raids.start_raid("the hills", 4) != null and raids.raid.stock_tile == pen.entrance_cell(), "raiders pick the pen")
	var thieves := world.system.combat.enemies().filter(func(e: Combatant) -> bool: return e.after_stock)
	_check(thieves.size() == 2, "every second raider goes for it")
	var left := 600.0
	while left > 0.0 and raids.raid != null:
		world.system.tick(0.1)
		world.system.move_workers(0.1)
		left -= 0.1
	_check(stolen[0] > 0 and pen.herd.count == count - stolen[0], "animals are driven off")


func _test_wounded() -> void:
	var world := _world(3)
	world.state.add_building(load("res://data/buildings/house.tres"), Vector2i(20, 20))
	var hurt := world.system.workers[0]
	hurt.tile = Vector2i(40, 40)
	hurt.walker.position = Worker.tile_centre(hurt.tile)
	hurt.lie_down()
	_check(not hurt.can_march() and not hurt.begin(WorkerTask.new()), "a knocked-out settler takes no orders")
	var left := 300.0
	while left > 0.0 and hurt.is_lying():
		world.system.tick(0.1)
		world.system.move_workers(0.1)
		left -= 0.1
	_check(not hurt.is_lying() and hurt.tile != Vector2i(40, 40), "a friend carries them home")
	hurt.lie_down()
	for hour in world.system.combat.def.lie_hours:
		world.system.combat.on_new_hour()
	_check(not hurt.is_lying(), "nobody comes: they get up by themselves")
	hurt.lie_down(3)
	hurt.ration = _bread
	hurt.ration_units = 2
	var entry := SaveWorkerSerializer._write_worker(hurt, world.state)
	var copy := Worker.new(_unit, null, Vector2i.ZERO)
	var context := SaveContext.new()
	context.resource_catalog = load("res://data/resource_catalog.tres")
	SaveWorkerSerializer._restore_condition(entry, copy, context)
	_check(copy.lying_hours == 3 and copy.ration == _bread and copy.ration_units == 2, "both survive a save")


func _test_ration() -> void:
	var world := _world(2)
	world.system.hunger_def = load("res://data/hunger.tres")
	var worker := world.system.workers[0]
	var bread := world.state.stockpile.total(_bread)
	world.system.march([worker] as Array[Worker], Vector2i(60, 60))
	_check(worker.ration == _bread and world.state.stockpile.total(_bread) < bread, "a far post: a meal is packed")
	worker.release_post()
	world.system.plan_jobs()
	var left := 2.0
	while left > 0.0:
		world.system.tick(0.1)
		left -= 0.1
	_check(worker.ration == null and world.state.stockpile.total(_bread) == bread, "uneaten, it goes back")


func _test_escort() -> void:
	var world := _world(5)
	for i in 6:
		world.state.add_building(load("res://data/buildings/house.tres"), Vector2i(20 + i * 5, 20))
	world.state.map_settings = load("res://data/default_map_settings.tres")
	RegionSystem.new(world.state, world.system).found()
	var caravans := world.stories.caravans
	caravans.def = caravans.def.duplicate()
	caravans.def.escort_chance = 1.0
	caravans.def.escort_from = 1
	caravans.def.escort_ambush_chance = 0.0
	caravans.on_new_day()
	_check(caravans.plea_place() != null, "a family asks for an escort")
	var ids := [world.system.workers[0].settler_id]
	_check(caravans.escort_problem(ids) == "Only armed settlers can escort", "the escort must be armed")
	world.system.workers[0].weapon = load("res://data/resources/sword.tres")
	_check(world.state.execute(EscortFamilyCommand.new(caravans, ids)), "the escort sets off")
	_check(caravans.plea.is_empty() and caravans.trips.size() == 1, "on the road")
	var trip := caravans.trips[0]
	caravans.trips.clear()
	var before := world.system.workers.size()
	caravans._arrive(trip)
	_check(world.system.workers.size() >= before + 3, "the escort and the family arrive")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
