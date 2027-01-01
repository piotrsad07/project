extends SceneTree
## What a raid leaves behind: graves and scorched ground, the bard's song, parley, a captive and
## ransom, revenge oaths and trophies.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_raid_story.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_marks_oaths_and_song()
	_test_parley()
	_test_captive()
	_test_trophies_and_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem


func _world(people: int) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(70, 70), {_wood: 100, _bread: 100})
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var service := PathfindingService.new(world.state, load("res://data/terrain_catalog.tres"))
	world.system = WorkerSystem.new(world.state, service)
	world.system.combat.rng.seed = 5
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(5 + i, 6))
		world.system.workers[i].age = 25
	return world


func _sighted(world: World) -> Raid:
	return world.system.raids.start_raid("the hills", 3, "Grim")


func _test_marks_oaths_and_song() -> void:
	var world := _world(6)
	var story := world.system.raid_story
	var bard_stage: BuildingDef = load("res://data/buildings/bard_stage.tres")
	var stage := world.state.add_building(bard_stage, Vector2i(20, 20))
	stage.construction = null
	var bard := world.system.workers[5]
	world.state.assign_worker(bard, stage)
	var dead := world.system.workers[0]
	var child := world.system.workers[1]
	child.mother_id = dead.settler_id
	var raid := _sighted(world)
	raid.stage = Raid.Stage.ATTACKING
	dead.tile = Vector2i(9, 9)
	world.system.combat.kill(dead)
	var saga := world.state.saga
	_check(saga.marks.has(Vector4i(9, 9, world.state.clock.day(), 1)), "a grave cross where they fell")
	_check(saga.oaths.get(child.settler_id, "") == "Grim", "their child swears revenge on the leader")
	story._on_battle_ended({"ground": [Vector2i(12, 12), Vector2i(12, 12)]})
	_check(saga.marks.filter(func(m: Vector4i) -> bool: return m.w == 0).size() == 1, "one scorched patch per tile")
	story._on_raid_ended(raid, {"loaded": 0, "animals": 0})
	_check(world.state.chronicle.entries.any(func(e: ChronicleEntry) -> bool: return e.text.contains(bard.display_name)),
			"the bard sings of it")
	_check(saga.song_until > world.state.clock.day(), "a victory song cheers for some days")
	_check(saga.trophies.size() == 1 and saga.oaths.is_empty(), "a trophy, and the oath is kept")
	var reasons: Array[HappinessReason] = []
	story.add_reasons(reasons)
	_check(reasons.size() == 1, "no trophy bonus without a Great Banner Hall")
	world.state.clock.total_hours += 24 * story.def.mark_days
	story.on_new_day()
	_check(saga.marks.is_empty(), "the marks fade after a year")


func _test_parley() -> void:
	var world := _world(4)
	var story := world.system.raid_story
	_sighted(world)
	var price := story.parley_price()
	_check(price == story.def.price_per_raider * 3, "bandits name a price")
	world.state.treasury.silver = 0
	_check(not world.state.execute(ParleyCommand.new(world.system)), "no silver, no parley")
	world.state.treasury.add(1000)
	_check(world.state.execute(ParleyCommand.new(world.system)), "pay them")
	_check(world.system.raids.raid == null and world.state.treasury.silver == 1000 - price, "they turn back")
	_sighted(world)
	_check(story.parley_price() > price, "the leader asks more each time")


func _test_captive() -> void:
	var world := _world(5)
	var story := world.system.raid_story
	var raid := _sighted(world)
	var taken := world.system.workers[2]
	world.state.treasury.silver = 0
	story._on_raid_ended(raid, {"loaded": 1, "animals": 0, "downed": [taken.settler_id]})
	_check(world.state.saga.captive == taken and world.system.workers.size() == 4, "a knocked-out settler is carried off")
	story._on_raid_ended(raid, {"loaded": 1, "animals": 0, "downed": [world.system.workers[0].settler_id]})
	_check(world.state.saga.captive == taken, "only one captive at a time")
	_check(not world.state.execute(RansomCommand.new(world.system)), "no silver, no ransom")
	world.state.treasury.add(story.def.ransom)
	_check(world.state.execute(RansomCommand.new(world.system)), "ransom them")
	_check(world.state.saga.captive == null and world.system.workers.size() == 5
			and taken.health == story.def.return_health and world.state.treasury.silver == 0, "home again, hurt")
	story._on_raid_ended(raid, {"loaded": 1, "animals": 0, "downed": [taken.settler_id]})
	world.state.clock.total_hours += 24 * story.def.captive_days
	story.on_new_day()
	_check(world.state.saga.captive == null and world.system.workers.size() == 5, "unpaid, they come home in the end")
	var few := _world(3)
	few.system.raid_story._on_raid_ended(raid, {"loaded": 1, "downed": [few.system.workers[0].settler_id]})
	_check(few.state.saga.captive == null, "never when only 3 adults are left")


func _test_trophies_and_save() -> void:
	var world := _world(5)
	var saga := world.state.saga
	world.system.camps.camp_burnt.emit("Grim")
	_check(saga.trophies.size() == 1, "a burnt camp gives a trophy")
	saga.marks.append(Vector4i(1, 2, 3, 1))
	saga.oaths[7] = "Grim"
	saga.parleys = 2
	var loaded := Saga.new()
	loaded.read(JSON.parse_string(JSON.stringify(saga.to_dictionary())))
	_check(loaded.marks == saga.marks and loaded.trophies == saga.trophies and loaded.parleys == 2
			and loaded.oaths.get(7, "") == "Grim", "the saga survives a save")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)
