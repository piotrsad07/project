extends SceneTree
## Health, injuries, bleeding (with and without a healer), healing, the dummy raider's seeded
## hits, and that health, bleeding and the save round trip hold.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_combat.gd

var _failures: int = 0
var _hut: BuildingDef = load("res://data/buildings/healers_hut.tres")
var _herbs: ResourceDef = load("res://data/resources/herbs.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_raider_key_is_free()
	_test_injury_and_healing()
	_test_bleeding()
	_test_raider()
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
	for i in people:
		world.system.spawn_worker_at(_unit, Vector2i(10 + i, 10))
		world.system.workers[i].age = 25
	return world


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
	_check(worker.health == 1, "nothing kills yet")


func _test_bleeding() -> void:
	var alone := _world(1)
	var worker: Worker = alone.system.workers[0]
	alone.combat.start_bleeding(worker)
	for hour in 7:
		alone.combat.on_new_hour()
	_check(worker.is_bleeding() and worker.health == 100 - 7 * 3, "3 lost an hour")
	alone.combat.on_new_day()
	_check(worker.health == 79, "no healing while bleeding")
	alone.combat.on_new_hour()
	_check(not worker.is_bleeding() and worker.health == 76, "closes by itself after 8 hours")

	var cared := _world(2, {_herbs: 5} as Dictionary[ResourceDef, int])
	var illness := IllnessSystem.new(load("res://data/illness.tres"), cared.state, cared.system)
	cared.combat.healers = illness
	cared.state.execute(AssignWorkerCommand.new(cared.system.workers[0], cared.state.add_building(_hut, Vector2i(4, 4))))
	var patient: Worker = cared.system.workers[1]
	cared.combat.start_bleeding(patient)
	cared.combat.on_new_hour()
	_check(not patient.is_bleeding() and patient.health == 97, "a healer stops it within an hour")
	_check(cared.state.stockpile.total(_herbs) == 4, "for one herb")
	patient.health = 40
	cared.combat.on_new_day()
	_check(patient.health == 70, "care heals 20 more")


func _test_raider() -> void:
	var fights: Array = []
	for run in 2:
		var world := _world(2)
		world.combat.rng.seed = 7
		_check(world.state.execute(ToggleDummyRaiderCommand.new(world.system, Vector2i(10, 11))), "the raider is put down")
		for i in 100:
			world.combat.tick(world.combat.def.hit_every_seconds)
		_check(world.system.workers[0].health < 100, "he hits those next to him")
		fights.append([world.system.workers[0].health, world.system.workers[1].health, world.system.workers[0].bleed_hours])
		world.state.execute(ToggleDummyRaiderCommand.new(world.system, Vector2i(10, 11)))
		_check(not world.combat.has_raider, "the same key takes him away")
	_check(fights[0] == fights[1], "the same seed gives the same fight")
	var far := _world(1)
	far.combat.set_raider(Vector2i(20, 20))
	far.combat.tick(100.0)
	_check(far.system.workers[0].health == 100, "out of reach is safe")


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
	_check(OverheadNeeds.of(worker).has(OverheadNeeds.Need.BLEEDING), "a drop shows over the head")
	main.worker_selector.select(worker)
	await process_frame
	var event: InputEventKey = InputMap.action_get_events(&"debug_raider")[0].duplicate()
	event.pressed = true
	main._unhandled_input(event)
	var path := "user://test_combat.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	var again: Worker = loaded.worker_system.worker_by_id(worker.settler_id) if loaded != null else null
	_check(again != null and again.health == 55 and again.bleed_hours == 0, "health and bleeding are saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
